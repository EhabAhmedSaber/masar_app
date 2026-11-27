import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/masar_badge.dart';
import '../../../../core/widgets/masar_button.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import '../../../../core/utils/lock_reason_helper.dart';
import '../../../courses/data/models/course_model.dart';
import '../cubit/lesson_cubit.dart';

class LessonDetailsScreen extends StatefulWidget {
  final int lessonId;

  const LessonDetailsScreen({super.key, required this.lessonId});

  @override
  State<LessonDetailsScreen> createState() => _LessonDetailsScreenState();
}

class _LessonDetailsScreenState extends State<LessonDetailsScreen> {
  final TextEditingController _noteController = TextEditingController();
  double _watchProgress = 0.0;
  double _lastReportedProgress = 0.0;
  double _savedPositionSeconds = 0.0;
  bool _isProgressInitialized = false;
  bool _isNoteInitialized = false;

  WebViewController? _webViewController;
  String? _loadedVideoUrl;

  @override
  void initState() {
    super.initState();
    _loadSavedProgress();
    context.read<LessonCubit>().loadLesson(widget.lessonId);
  }

  void _loadSavedProgress() {
    try {
      final prefs = sl<SharedPreferences>();
      final pos = prefs.getDouble('lesson_${widget.lessonId}_pos') ?? 0.0;
      final pct = prefs.getDouble('lesson_${widget.lessonId}_percent') ?? 0.0;
      // Only restore partial in-progress watch status locally. Full completion (100%)
      // is always verified against the backend authoritative record.
      if (pct > 0 && pct < 100.0) {
        setState(() {
          _savedPositionSeconds = pos;
          _watchProgress = pct;
          _lastReportedProgress = pct;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _noteController.dispose();
    if (_savedPositionSeconds > 0 || _watchProgress > 0) {
      try {
        final prefs = sl<SharedPreferences>();
        prefs.setDouble('lesson_${widget.lessonId}_pos', _savedPositionSeconds);
        prefs.setDouble('lesson_${widget.lessonId}_percent', _watchProgress);
      } catch (_) {}
    }
    super.dispose();
  }

  String _sanitizeVideoUrl(String raw) {
    String clean = raw.trim();
    if (clean.contains('<iframe')) {
      final iframeMatch =
          RegExp(r'src="([^"]+)"', caseSensitive: false).firstMatch(clean) ??
              RegExp(r"src='([^']+)'", caseSensitive: false).firstMatch(clean);
      if (iframeMatch != null && iframeMatch.groupCount >= 1) {
        clean = iframeMatch.group(1)!;
      }
    }
    // Unescape common HTML entities
    clean = clean
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");
    return clean;
  }

  String? _extractYoutubeId(String url) {
    final clean = _sanitizeVideoUrl(url);
    if (clean.isEmpty) return null;

    if (RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(clean)) {
      return clean;
    }

    final regExp = RegExp(
      r'(?:youtu\.be\/|youtube\.com\/(?:embed\/|v\/|shorts\/|live\/|watch\?v=|watch\?.+?&v=)|youtube-nocookie\.com\/embed\/)([a-zA-Z0-9_-]{11})',
      caseSensitive: false,
    );
    final match = regExp.firstMatch(clean);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }
    return null;
  }

  String? _getVimeoEmbedUrl(String raw) {
    var clean = _sanitizeVideoUrl(raw);
    if (!clean.toLowerCase().contains('vimeo.com')) return null;

    try {
      final uri = Uri.parse(clean);
      final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();

      int idIndex = -1;
      for (int i = 0; i < segments.length; i++) {
        if (RegExp(r'^[0-9]+$').hasMatch(segments[i])) {
          idIndex = i;
          break;
        }
      }

      String? videoId;
      String? hash;

      if (idIndex != -1) {
        videoId = segments[idIndex];
        hash = uri.queryParameters['h'] ??
            uri.queryParameters['amp;h'] ??
            RegExp(r'[?&](?:amp;)?h=([a-zA-Z0-9]+)').firstMatch(raw)?.group(1);

        if (hash == null && idIndex + 1 < segments.length) {
          final candidate = segments[idIndex + 1];
          if (!candidate.toLowerCase().startsWith('video') &&
              !candidate.toLowerCase().startsWith('channel') &&
              !candidate.toLowerCase().startsWith('manage')) {
            hash = candidate;
          }
        }
      }

      if (videoId != null) {
        final queryParams = <String>[];
        if (hash != null && hash.isNotEmpty) {
          queryParams.add('h=$hash');
        }
        queryParams.add('autoplay=1');
        queryParams.add('playsinline=1');
        // Critical: pass academy referrer for Vimeo domain-level privacy check
        queryParams.add('referrer=https%3A%2F%2Fmasar-academy.cybercodeeg.com%2F');

        uri.queryParameters.forEach((k, v) {
          final cleanKey = k.replaceAll('amp;', '');
          if (cleanKey != 'h' &&
              cleanKey != 'autoplay' &&
              cleanKey != 'playsinline' &&
              cleanKey != 'referrer') {
            queryParams.add('$cleanKey=$v');
          }
        });

        return 'https://player.vimeo.com/video/$videoId?${queryParams.join('&')}';
      }
    } catch (_) {}

    var fallback = clean;
    if (!fallback.contains('referrer=')) {
      final sep = fallback.contains('?') ? '&' : '?';
      fallback = '$fallback${sep}referrer=https%3A%2F%2Fmasar-academy.cybercodeeg.com%2F';
    }
    if (!fallback.contains('autoplay=')) {
      final sep = fallback.contains('?') ? '&' : '?';
      fallback = '$fallback${sep}autoplay=1';
    }
    if (!fallback.contains('playsinline=')) {
      final sep = fallback.contains('?') ? '&' : '?';
      fallback = '$fallback${sep}playsinline=1';
    }
    return fallback;
  }

  void _setupPlayer(
    String rawUrl,
    double initialProgress, [
    double startPositionSeconds = 0.0,
  ]) {
    final cleanUrl = _sanitizeVideoUrl(rawUrl);
    if (cleanUrl.isEmpty) return;
    if (cleanUrl == _loadedVideoUrl && _webViewController != null) return;
    _loadedVideoUrl = cleanUrl;

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setUserAgent(
          'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36')
      ..addJavaScriptChannel(
        'WatchProgress',
        onMessageReceived: (JavaScriptMessage message) {
          if (!mounted) return;
          try {
            final data = jsonDecode(message.message);
            if (data['event'] == 'ended') {
              // Ensure we only mark finished if video actually played meaningfully
              if (_savedPositionSeconds > 5.0 || _watchProgress > 40.0) {
                try {
                  final prefs = sl<SharedPreferences>();
                  prefs.setDouble('lesson_${widget.lessonId}_pos', 0.0);
                  prefs.setDouble('lesson_${widget.lessonId}_percent', 100.0);
                } catch (_) {}
                if (_watchProgress < 100.0) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _watchProgress < 100.0) {
                      setState(() {
                        _watchProgress = 100.0;
                      });
                      context
                          .read<LessonCubit>()
                          .updateWatchProgress(widget.lessonId, 100);
                    }
                  });
                }
              }
              return;
            }

            if (data['position'] != null && data['duration'] != null) {
              final cur = (data['position'] as num).toDouble();
              final dur = (data['duration'] as num).toDouble();
              if (dur > 0 && cur >= 0) {
                _savedPositionSeconds = cur;
                try {
                  final prefs = sl<SharedPreferences>();
                  prefs.setDouble('lesson_${widget.lessonId}_pos', cur);
                } catch (_) {}

                final currentPercent =
                    (cur / dur * 100.0).clamp(0.0, 100.0);
                if (currentPercent >= 95.0) {
                  if (_watchProgress < 100.0) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && _watchProgress < 100.0) {
                        setState(() {
                          _watchProgress = 100.0;
                        });
                        try {
                          final prefs = sl<SharedPreferences>();
                          prefs.setDouble(
                              'lesson_${widget.lessonId}_percent', 100.0);
                        } catch (_) {}
                        context
                            .read<LessonCubit>()
                            .updateWatchProgress(widget.lessonId, 100);
                      }
                    });
                  }
                } else if (currentPercent > _watchProgress) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && currentPercent > _watchProgress) {
                      setState(() {
                        _watchProgress = currentPercent;
                      });
                      try {
                        final prefs = sl<SharedPreferences>();
                        prefs.setDouble(
                            'lesson_${widget.lessonId}_percent', currentPercent);
                      } catch (_) {}

                      if ((_watchProgress - _lastReportedProgress) >= 5.0) {
                        _lastReportedProgress = _watchProgress;
                        context.read<LessonCubit>().updateWatchProgress(
                              widget.lessonId,
                              _watchProgress.toInt(),
                            );
                      }
                    }
                  });
                }
              }
            }
          } catch (_) {}
        },
      );

    if (controller.platform is AndroidWebViewController) {
      (controller.platform as AndroidWebViewController)
          .setMediaPlaybackRequiresUserGesture(false);
    }

    final youtubeId = _extractYoutubeId(cleanUrl);
    final vimeoEmbedUrl = _getVimeoEmbedUrl(cleanUrl);
    final int startSeconds = startPositionSeconds.toInt();

    debugPrint('>>> [VideoPlayer] raw: $rawUrl');
    debugPrint('>>> [VideoPlayer] clean: $cleanUrl');
    debugPrint('>>> [VideoPlayer] ytId: $youtubeId (start: ${startSeconds}s)');
    debugPrint('>>> [VideoPlayer] vimeo: $vimeoEmbedUrl (start: ${startSeconds}s)');

    const academyBaseUrl = 'https://masar-academy.cybercodeeg.com/';

    if (youtubeId != null) {
      // 1. YouTube Video with YT Iframe API + postMessage fallback + seek to start position
      final startYt = startSeconds > 0 ? '&start=$startSeconds' : '';
      final htmlContent = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <meta name="referrer" content="always">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body, html { width: 100%; height: 100%; background: #000; overflow: hidden; }
    iframe { width: 100%; height: 100%; border: none; }
  </style>
</head>
<body>
  <iframe
    id="ytplayer"
    width="100%"
    height="100%"
    src="https://www.youtube.com/embed/$youtubeId?autoplay=1&playsinline=1&rel=0&modestbranding=1&enablejsapi=1&origin=https://masar-academy.cybercodeeg.com$startYt"
    title="YouTube video player"
    frameborder="0"
    allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
    referrerpolicy="strict-origin-when-cross-origin"
    allowfullscreen>
  </iframe>
  <script src="https://www.youtube.com/iframe_api"></script>
  <script>
    var ytPlayer = null;
    var pollTimer = null;
    var hasSeeked = false;

    function onYouTubeIframeAPIReady() {
      try {
        ytPlayer = new YT.Player('ytplayer', {
          events: {
            'onReady': onPlayerReady,
            'onStateChange': onPlayerStateChange
          }
        });
      } catch(e) {}
    }

    function onPlayerReady(event) {
      if ($startSeconds > 0 && !hasSeeked) {
        hasSeeked = true;
        try { ytPlayer.seekTo($startSeconds, true); } catch(e) {}
      }
      startProgressPolling();
    }

    function onPlayerStateChange(event) {
      if (event.data === 0) { // ENDED
        if (pollTimer) { clearInterval(pollTimer); pollTimer = null; }
        if (window.WatchProgress) {
          WatchProgress.postMessage(JSON.stringify({event: 'ended'}));
        }
      } else if (event.data === 1) { // PLAYING
        if ($startSeconds > 0 && !hasSeeked) {
          hasSeeked = true;
          try { ytPlayer.seekTo($startSeconds, true); } catch(e) {}
        }
        startProgressPolling();
      }
    }

    function startProgressPolling() {
      if (pollTimer) return;
      pollTimer = setInterval(function() {
        try {
          if (ytPlayer && ytPlayer.getCurrentTime && ytPlayer.getDuration) {
            var cur = ytPlayer.getCurrentTime();
            var dur = ytPlayer.getDuration();
            if (dur > 0 && window.WatchProgress) {
              WatchProgress.postMessage(JSON.stringify({position: cur, duration: dur}));
            }
          }
        } catch(e) {}
      }, 1000);
    }

    // Fallback: postMessage listener for infoDelivery
    window.addEventListener('message', function(event) {
      if (!event.data) return;
      try {
        var data = typeof event.data === 'string' ? JSON.parse(event.data) : event.data;
        if (data.event === 'infoDelivery' && data.info) {
          var cur = data.info.currentTime;
          var dur = data.info.duration;
          if (cur !== undefined && dur !== undefined && dur > 0 && window.WatchProgress) {
            WatchProgress.postMessage(JSON.stringify({position: cur, duration: dur}));
          }
          if (data.info.playerState === 0 && window.WatchProgress) {
            if (pollTimer) { clearInterval(pollTimer); pollTimer = null; }
            WatchProgress.postMessage(JSON.stringify({event: 'ended'}));
          }
        }
      } catch(e) {}
    });

    setInterval(function() {
      var frame = document.getElementById('ytplayer');
      if (frame && frame.contentWindow) {
        frame.contentWindow.postMessage(JSON.stringify({event: 'listening', id: 1}), '*');
        frame.contentWindow.postMessage(JSON.stringify({event: 'command', func: 'addEventListener', args: ['onStateChange']}), '*');
      }
    }, 1500);

    setTimeout(function() {
      if (!ytPlayer && window.YT && window.YT.Player) {
        onYouTubeIframeAPIReady();
      }
    }, 1200);
  </script>
</body>
</html>
''';
      controller.loadHtmlString(htmlContent, baseUrl: academyBaseUrl);
    } else if (vimeoEmbedUrl != null) {
      // 2. Vimeo Video with player.js event listener and seek to start position
      final startVimeo = startSeconds > 0 ? '#t=${startSeconds}s' : '';
      final htmlContent = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <meta name="referrer" content="always">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body, html { width: 100%; height: 100%; background: #000; overflow: hidden; }
    iframe { width: 100%; height: 100%; border: none; }
  </style>
</head>
<body>
  <iframe
    id="vimeoplayer"
    src="$vimeoEmbedUrl$startVimeo"
    width="100%"
    height="100%"
    frameborder="0"
    allow="autoplay; fullscreen; picture-in-picture; encrypted-media; accelerometer; gyroscope"
    referrerpolicy="unsafe-url"
    allowfullscreen>
  </iframe>
  <script src="https://player.vimeo.com/api/player.js"></script>
  <script>
    var vimeoStartedPlaying = false;
    function initVimeo() {
      if (typeof Vimeo === 'undefined' || !Vimeo.Player) {
        setTimeout(initVimeo, 300);
        return;
      }
      try {
        var iframe = document.querySelector('#vimeoplayer');
        if (!iframe) {
          setTimeout(initVimeo, 300);
          return;
        }
        var player = new Vimeo.Player(iframe);
        if ($startSeconds > 0) {
          player.setCurrentTime($startSeconds).catch(function(e) {});
        }
        player.on('play', function() {
          vimeoStartedPlaying = true;
        });
        player.on('timeupdate', function(data) {
          if (data && data.duration > 0 && window.WatchProgress) {
            vimeoStartedPlaying = true;
            WatchProgress.postMessage(JSON.stringify({
              position: data.seconds,
              duration: data.duration
            }));
          }
        });
        player.on('ended', function() {
          if (vimeoStartedPlaying && window.WatchProgress) {
            WatchProgress.postMessage(JSON.stringify({event: 'ended'}));
          }
        });
      } catch(e) {
        setTimeout(initVimeo, 500);
      }
    }
    initVimeo();
  </script>
</body>
</html>
''';
      controller.loadHtmlString(htmlContent, baseUrl: academyBaseUrl);
    } else {
      // 3. Direct Video file or other video URL
      final lower = cleanUrl.toLowerCase();
      final isDirectVideo = lower.endsWith('.mp4') ||
          lower.endsWith('.m3u8') ||
          lower.endsWith('.webm') ||
          lower.endsWith('.mov') ||
          lower.endsWith('.ogg') ||
          lower.contains('.mp4?') ||
          lower.contains('.m3u8?');

      if (isDirectVideo) {
        final htmlContent = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body, html { width: 100%; height: 100%; background: #000; overflow: hidden; display: flex; align-items: center; justify-content: center; }
    video { width: 100%; height: 100%; object-fit: contain; }
  </style>
</head>
<body>
  <video id="v" controls autoplay playsinline webkit-playsinline style="width: 100%; height: 100%;">
    <source src="$cleanUrl">
    <p style="color: white; text-align: center; font-family: sans-serif;">تعذر تشغيل هذا الفيديو</p>
  </video>
  <script>
    var v = document.getElementById('v');
    if ($startSeconds > 0) {
      v.currentTime = $startSeconds;
    }
    v.addEventListener('timeupdate', function() {
      if (v.duration > 0 && window.WatchProgress) {
        WatchProgress.postMessage(JSON.stringify({
          position: v.currentTime,
          duration: v.duration
        }));
      }
    });
    v.addEventListener('ended', function() {
      if (window.WatchProgress) {
        WatchProgress.postMessage(JSON.stringify({event: 'ended'}));
      }
    });
  </script>
</body>
</html>
''';
        controller.loadHtmlString(htmlContent);
      } else {
        // Any other iframe / web embed link
        final htmlContent = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <meta name="referrer" content="strict-origin-when-cross-origin">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body, html { width: 100%; height: 100%; background: #000; overflow: hidden; }
    iframe { width: 100%; height: 100%; border: none; }
  </style>
</head>
<body>
  <iframe
    src="$cleanUrl"
    width="100%"
    height="100%"
    frameborder="0"
    allow="autoplay; fullscreen; picture-in-picture; encrypted-media"
    referrerpolicy="strict-origin-when-cross-origin"
    allowfullscreen>
  </iframe>
</body>
</html>
''';
        controller.loadHtmlString(htmlContent, baseUrl: academyBaseUrl);
      }
    }

    setState(() {
      _webViewController = controller;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.lessonDetails),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: BlocConsumer<LessonCubit, LessonState>(
        listener: (context, state) {
          if (state is LessonLoaded) {
            if (!_isNoteInitialized) {
              if (state.lesson.note != null) {
                _noteController.text = state.lesson.note!;
              }
              _isNoteInitialized = true;
            }

            if (!_isProgressInitialized) {
              _isProgressInitialized = true;
              final serverProgress = state.lesson.watchPercent;
              if (state.lesson.isCompleted || serverProgress >= 98.0) {
                _watchProgress = 100.0;
                _lastReportedProgress = 100.0;
              } else if (serverProgress > 0) {
                _watchProgress = serverProgress;
                _lastReportedProgress = serverProgress;
              } else {
                // If server confirms 0% progress and uncompleted, reset any stale 100% local cache
                if (_watchProgress >= 100.0 && !state.lesson.isCompleted) {
                  _watchProgress = 0.0;
                  _lastReportedProgress = 0.0;
                  try {
                    final prefs = sl<SharedPreferences>();
                    prefs.remove('lesson_${widget.lessonId}_percent');
                    prefs.remove('lesson_${widget.lessonId}_pos');
                  } catch (_) {}
                }
              }
              if (_savedPositionSeconds <= 0 &&
                  serverProgress > 0 &&
                  state.lesson.durationMinutes > 0) {
                _savedPositionSeconds = (serverProgress / 100.0) *
                    (state.lesson.durationMinutes * 60);
              }
            }

            // Setup in-app video player (YouTube, Vimeo, MP4, direct links) - Only for video lessons
            if (state.lesson.isVideoKind &&
                !state.lesson.isLocked &&
                state.lesson.videoUrl != null &&
                state.lesson.videoUrl!.trim().isNotEmpty) {
              _setupPlayer(
                state.lesson.videoUrl!,
                _watchProgress,
                _savedPositionSeconds,
              );
            }

            if (state.noteSavedMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    state.noteSavedMessage!,
                    style: const TextStyle(fontFamily: 'Cairo'),
                  ),
                  backgroundColor: AppColors.primary,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            }
          }
        },
        builder: (context, state) {
          if (state is LessonLoading) {
            return _buildLoading();
          } else if (state is LessonError) {
            return MasarErrorWidget(
              message: state.message,
              onRetry: () =>
                  context.read<LessonCubit>().loadLesson(widget.lessonId),
            );
          } else if (state is LessonLoaded) {
            final lesson = state.lesson;

            if (lesson.isVideoKind &&
                !lesson.isLocked &&
                lesson.videoUrl != null &&
                lesson.videoUrl!.trim().isNotEmpty &&
                _webViewController == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _webViewController == null) {
                  _setupPlayer(
                    lesson.videoUrl!,
                    _watchProgress,
                    _savedPositionSeconds,
                  );
                }
              });
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Header Hero: Exam Hero for quiz lessons, Video Player for video lessons
                  if (lesson.isQuizKind)
                    _buildQuizHero(lesson)
                  else
                    _buildVideoPlayer(lesson),
                  const SizedBox(height: 14),

                  // 2. Synchronized Watch Progress Indicator (Video only, follows video playback)
                  if (lesson.isVideoKind &&
                      !lesson.isLocked &&
                      lesson.videoUrl != null &&
                      lesson.videoUrl!.trim().isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _watchProgress >= 100
                              ? AppColors.success.withOpacity(0.35)
                              : AppColors.primary.withOpacity(0.15),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 300),
                                      transitionBuilder: (child, anim) =>
                                          ScaleTransition(scale: anim, child: child),
                                      child: Icon(
                                        _watchProgress >= 95 || lesson.isCompleted
                                            ? Icons.check_circle_rounded
                                            : Icons.smart_display_rounded,
                                        key: ValueKey(_watchProgress >= 95 || lesson.isCompleted),
                                        size: 18,
                                        color: _watchProgress >= 95 || lesson.isCompleted
                                            ? AppColors.success
                                            : AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: TweenAnimationBuilder<double>(
                                        duration: const Duration(milliseconds: 500),
                                        curve: Curves.easeOutCubic,
                                        tween: Tween<double>(begin: 0, end: _watchProgress),
                                        builder: (context, val, _) {
                                          return Text(
                                            'نسبة المشاهدة: ${val.toInt()}%',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: val >= 95 || lesson.isCompleted
                                                  ? AppColors.success
                                                  : AppColors.primaryDark,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: (_watchProgress >= 95 || lesson.isCompleted)
                                    ? const MasarBadge(
                                        key: ValueKey('done'),
                                        text: 'مكتمل - الاختبار متاح',
                                        variant: MasarBadgeVariant.success,
                                      )
                                    : const Text(
                                        key: ValueKey('waiting'),
                                        'تابع المشاهدة لفتح الاختبار',
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: TweenAnimationBuilder<double>(
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.easeOutCubic,
                              tween: Tween<double>(
                                begin: 0.0,
                                end: (_watchProgress / 100.0).clamp(0.0, 1.0),
                              ),
                              builder: (context, val, _) {
                                return LinearProgressIndicator(
                                  value: val,
                                  minHeight: 8,
                                  backgroundColor: AppColors.surfaceVariant,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    val >= 0.95 || lesson.isCompleted
                                        ? AppColors.success
                                        : AppColors.primary,
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),
                  ],

                  // 3. Lesson Title & Duration
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          lesson.title.trim().isNotEmpty
                              ? lesson.title
                              : (lesson.order > 0
                                  ? 'الدرس ${lesson.order}'
                                  : 'تفاصيل الدرس'),
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (lesson.isQuizKind)
                        const MasarBadge(
                          text: 'امتحان',
                          variant: MasarBadgeVariant.accent,
                        )
                      else if (lesson.durationMinutes > 0)
                        MasarBadge(
                          text: '${lesson.durationMinutes} دقيقة',
                          variant: MasarBadgeVariant.neutral,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (!lesson.isLocked &&
                      lesson.description != null &&
                      lesson.description!.isNotEmpty) ...[
                    Text(
                      lesson.description!,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // 4. Quiz CTA Card (only for video lessons that have an attached quiz)
                  if (lesson.isVideoKind && lesson.hasQuiz) ...[
                    _buildQuizCard(lesson),
                    const SizedBox(height: 20),
                  ],

                  // 5. Attachments Section (only if not locked, not quiz kind, and has attachments)
                  if (!lesson.isLocked &&
                      !lesson.isQuizKind &&
                      lesson.attachments.isNotEmpty) ...[
                    _buildAttachmentsSection(lesson),
                    const SizedBox(height: 24),
                  ],

                  // 6. Student Notes Section
                  const Text(
                    AppStrings.notes,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  MasarCard(
                    padding: const EdgeInsets.all(16),
                    borderRadius: 16,
                    child: Column(
                      children: [
                        TextField(
                          controller: _noteController,
                          maxLines: 4,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                          decoration: const InputDecoration(
                            hintText: AppStrings.noteHint,
                            hintStyle: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              color: AppColors.textTertiary,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: MasarButton(
                            text: AppStrings.saveNote,
                            width: 140,
                            height: 40,
                            isLoading: state.isNoteSaving,
                            onPressed: () {
                              context.read<LessonCubit>().saveStudentNote(
                                    widget.lessonId,
                                    _noteController.text.trim(),
                                  );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          }
          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildQuizHero(LessonModel lesson) {
    final bool isLocked = lesson.isLocked || lesson.contentLocked;
    final String lockMessage = lesson.videoMessage ??
        LockReasonHelper.getReasonArabicMessage(
          lesson.lockReason,
          defaultMessage:
              'هذا الامتحان مقفل حالياً، يرجى إكمال متطلبات الكورس أولاً',
        );

    if (isLocked) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFF1E272E),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_rounded,
                size: 38,
                color: Colors.amber,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'هذا الامتحان مقفل',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textWhite,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              lockMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                color: AppColors.textWhite.withOpacity(0.85),
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    }

    final isAnswered = lesson.isQuizAnswered;
    final isPassed = lesson.isQuizPassed;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.25),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.quiz_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'امتحان تسلسلي',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lesson.title.trim().isNotEmpty
                          ? lesson.title
                          : 'امتحان الدرس',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isAnswered)
                MasarBadge(
                  text: isPassed ? 'تم الاجتياز' : 'تم التسليم',
                  variant: isPassed
                      ? MasarBadgeVariant.success
                      : MasarBadgeVariant.warning,
                ),
            ],
          ),
          const SizedBox(height: 20),
          MasarButton(
            text: isAnswered ? 'إعادة الامتحان' : 'بدء الامتحان',
            icon: Icons.play_arrow_rounded,
            height: 46,
            variant: MasarButtonVariant.secondary,
            onPressed: () async {
              await context.push('/quiz/${widget.lessonId}');
              if (context.mounted) {
                context.read<LessonCubit>().loadLesson(widget.lessonId);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPlayer(LessonModel lesson) {
    if (lesson.isLocked) {
      return Container(
        height: 215,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFF1E272E),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_rounded,
                size: 36,
                color: Colors.amber,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'هذا الدرس مقفل',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textWhite,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              lesson.videoMessage ??
                  LockReasonHelper.getReasonArabicMessage(
                    lesson.lockReason,
                    defaultMessage:
                        'يجب إكمال الدرس السابق واختباره أولاً لتتمكن من فتح هذا الدرس',
                  ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                color: AppColors.textWhite.withOpacity(0.8),
              ),
            ),
          ],
        ),
      );
    }

    // In-App Video Player (WebView)
    if (_webViewController != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 215,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: WebViewWidget(controller: _webViewController!),
        ),
      );
    }

    final hasVideo =
        lesson.videoUrl != null && lesson.videoUrl!.trim().isNotEmpty;

    if (!hasVideo) {
      return Container(
        height: 215,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.videocam_off_rounded,
              size: 46,
              color: AppColors.textWhite.withOpacity(0.6),
            ),
            const SizedBox(height: 8),
            const Text(
              'لا يتوفر رابط فيديو لهذا الدرس حالياً',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                color: AppColors.textWhite,
              ),
            ),
          ],
        ),
      );
    }

    // Loading player state
    return Container(
      height: 215,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildQuizCard(LessonModel lesson) {
    final quizTitle = lesson.quizTitle?.isNotEmpty == true
        ? lesson.quizTitle!
        : 'اختبار الدرس';

    final bool isCompleted = lesson.isCompleted || _watchProgress >= 95.0;
    // Quiz unlocks if backend allows it OR user reached completion threshold
    final bool isLocked = (lesson.isQuizLocked && !isCompleted) &&
        !lesson.isQuizAnswered &&
        !lesson.isQuizPassed;

    final isAnswered = lesson.isQuizAnswered;
    final isPassed = lesson.isQuizPassed;

    return Opacity(
      opacity: isLocked ? 0.6 : 1.0,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          if (isLocked) {
            final reasonText = lesson.quizReason == 'video_not_opened'
                ? 'يجب فتح ومشاهدة الفيديو أولاً لتمكين الاختبار'
                : (lesson.videoMessage ??
                    LockReasonHelper.getReasonArabicMessage(
                      lesson.quizReason,
                      defaultMessage:
                          'الاختبار مقفل حالياً، يرجى متابعة متطلبات الدرس',
                    ));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  reasonText,
                  style: const TextStyle(fontFamily: 'Cairo'),
                ),
                backgroundColor: AppColors.textPrimary,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          } else {
            // If watchProgress reached threshold locally, ensure server receives progress
            if (_watchProgress >= 95.0) {
              context.read<LessonCubit>().updateWatchProgress(widget.lessonId, 100);
            }
            await context.push('/quiz/${widget.lessonId}');
            if (context.mounted) {
              context.read<LessonCubit>().loadLesson(widget.lessonId);
            }
          }
        },
        child: MasarCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 16,
          color: isLocked
              ? AppColors.surfaceVariant.withOpacity(0.4)
              : (isAnswered
                  ? (isPassed
                      ? const Color(0xFFE8F8F5)
                      : const Color(0xFFFDEBD0))
                  : const Color(0xFFE8F6F3)),
          border: Border.all(
            color: isLocked
                ? AppColors.border
                : (isAnswered
                    ? (isPassed
                        ? AppColors.success.withOpacity(0.5)
                        : Colors.orange.withOpacity(0.5))
                    : AppColors.primary.withOpacity(0.4)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isLocked
                      ? AppColors.textTertiary.withOpacity(0.12)
                      : AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isLocked
                      ? Icons.lock_rounded
                      : (isAnswered
                          ? (isPassed
                              ? Icons.check_circle_rounded
                              : Icons.replay_rounded)
                          : Icons.quiz_rounded),
                  color: isLocked
                      ? AppColors.textSecondary
                      : (isAnswered
                          ? (isPassed ? AppColors.success : Colors.orange)
                          : AppColors.primary),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      quizTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isLocked
                            ? AppColors.textSecondary
                            : AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isLocked
                          ? 'أكمل مشاهدة الفيديو لفتح الاختبار (${_watchProgress.toInt()}%)'
                          : (isAnswered
                              ? (isPassed
                                  ? 'تم اجتياز الاختبار بنجاح'
                                  : 'تم حل الاختبار سابقاً')
                              : 'اختبر فهمك لمحتوى هذا الدرس واكسب نقاطك'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: isLocked
                            ? AppColors.textTertiary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isLocked ? AppColors.surfaceVariant : AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isLocked
                      ? null
                      : [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isLocked ? Icons.lock_outline : Icons.play_arrow_rounded,
                      size: 15,
                      color: isLocked ? AppColors.textTertiary : Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isLocked
                          ? 'مقفل'
                          : (isAnswered ? 'إعادة الاختبار' : 'بدء الاختبار'),
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isLocked ? AppColors.textTertiary : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttachmentsSection(LessonModel lesson) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.attach_file_rounded,
                size: 20, color: AppColors.primary),
            const SizedBox(width: 6),
            const Text(
              'المرفقات والملفات',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            if (lesson.attachments.isNotEmpty)
              MasarBadge(
                text: '${lesson.attachments.length} ملفات',
                variant: MasarBadgeVariant.primary,
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (lesson.attachments.isEmpty)
          MasarCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            borderRadius: 14,
            color: AppColors.surfaceVariant.withOpacity(0.4),
            child: const Row(
              children: [
                Icon(
                  Icons.folder_open_rounded,
                  size: 22,
                  color: AppColors.textTertiary,
                ),
                SizedBox(width: 10),
                Text(
                  'لا توجد ملفات مرفقة لهذا الدرس',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          ...lesson.attachments.map((att) {
            String title = 'ملف مرفق';
            String? fileUrl;
            if (att is Map) {
              title = att['title']?.toString() ??
                  att['name']?.toString() ??
                  'ملف مرفق';
              fileUrl =
                  att['url']?.toString() ?? att['file_url']?.toString();
            } else if (att is String) {
              fileUrl = att;
              title = att.split('/').last;
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: MasarCard(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                borderRadius: 12,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.description_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (fileUrl != null && fileUrl.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.download_rounded,
                            color: AppColors.primary),
                        onPressed: () async {
                          final uri = Uri.parse(fileUrl!);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri,
                                mode: LaunchMode.externalApplication);
                          }
                        },
                      ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: const [
          MasarShimmer(width: double.infinity, height: 215, borderRadius: 18),
          SizedBox(height: 20),
          MasarShimmer(width: double.infinity, height: 24, borderRadius: 8),
          SizedBox(height: 12),
          MasarShimmer(width: double.infinity, height: 70, borderRadius: 16),
          SizedBox(height: 20),
          MasarShimmer(width: double.infinity, height: 140, borderRadius: 16),
        ],
      ),
    );
  }
}
