import '../../domain/entities/course.dart';
import '../../../exams/data/models/exam_model.dart';
import '../../../../core/utils/lock_reason_helper.dart';

class CategoryModel extends Category {
  const CategoryModel({
    required super.id,
    required super.name,
    super.icon,
    super.coursesCount,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      icon: json['icon']?.toString(),
      coursesCount: int.tryParse(json['courses_count']?.toString() ?? '0') ?? 0,
    );
  }
}

class CourseSectionModel extends CourseSection {
  final List<LessonModel> items;
  final List<ExamModel> exams;

  const CourseSectionModel({
    required super.id,
    required super.title,
    super.sortOrder = 0,
    this.items = const [],
    this.exams = const [],
  }) : super(items: items);

  factory CourseSectionModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] ?? json['lessons'];
    List<LessonModel> itemsList = [];
    if (rawItems is List) {
      itemsList = rawItems
          .whereType<Map<String, dynamic>>()
          .map((e) => LessonModel.fromJson(e))
          .toList();
      itemsList.sort((a, b) => a.order.compareTo(b.order));
    }

    final int sectionId = int.tryParse(json['id']?.toString() ?? '0') ?? 0;
    final String sectionTitle =
        json['title']?.toString() ?? json['name']?.toString() ?? '';

    final rawExams = json['exams'];
    List<ExamModel> examsList = [];
    if (rawExams is List) {
      examsList = rawExams
          .whereType<Map<String, dynamic>>()
          .map((e) {
            final em = ExamModel.fromJson(e);
            return em.copyWith(
              sectionId: em.sectionId ?? (sectionId > 0 ? sectionId : null),
              sectionTitle: em.sectionTitle ??
                  (sectionTitle.isNotEmpty ? sectionTitle : null),
            );
          })
          .toList();
    }

    return CourseSectionModel(
      id: sectionId,
      title: sectionTitle,
      sortOrder: int.tryParse(json['sort_order']?.toString() ??
              json['order']?.toString() ??
              json['position']?.toString() ??
              '0') ??
          0,
      items: itemsList,
      exams: examsList,
    );
  }
}

class CourseCurriculumModel {
  final List<CourseSectionModel> sections;
  final List<LessonModel> lessons;
  final List<ExamModel> rootExams;

  const CourseCurriculumModel({
    this.sections = const [],
    this.lessons = const [],
    this.rootExams = const [],
  });

  factory CourseCurriculumModel.fromJson(dynamic json) {
    Map<String, dynamic> data;
    if (json is Map<String, dynamic>) {
      if (json.containsKey('data') && json['data'] is Map<String, dynamic>) {
        data = json['data'] as Map<String, dynamic>;
      } else {
        data = json;
      }
    } else if (json is List) {
      final sections = json
          .whereType<Map<String, dynamic>>()
          .map((s) => CourseSectionModel.fromJson(s))
          .toList();
      final allLessons = sections.expand((s) => s.items).toList();
      return CourseCurriculumModel(
        sections: sections,
        lessons: allLessons,
        rootExams: const [],
      );
    } else {
      return const CourseCurriculumModel();
    }

    final rawSections = data['sections'];
    List<CourseSectionModel> sectionsList = [];
    if (rawSections is List) {
      sectionsList = rawSections
          .whereType<Map<String, dynamic>>()
          .map((s) => CourseSectionModel.fromJson(s))
          .toList();
    }

    final rawLessons = data['lessons'];
    List<LessonModel> lessonsList = [];
    if (rawLessons is List) {
      lessonsList = rawLessons
          .whereType<Map<String, dynamic>>()
          .map((l) => LessonModel.fromJson(l))
          .toList();
    } else if (sectionsList.isNotEmpty) {
      lessonsList = sectionsList.expand((s) => s.items).toList();
    }

    final rawExams = data['exams'];
    List<ExamModel> rootExamsList = [];
    if (rawExams is List) {
      for (final e in rawExams) {
        if (e is Map<String, dynamic>) {
          final exam = ExamModel.fromJson(e);
          if (exam.sectionId != null &&
              exam.sectionId != 0 &&
              sectionsList.isNotEmpty) {
            final secIdx =
                sectionsList.indexWhere((s) => s.id == exam.sectionId);
            if (secIdx != -1) {
              final sec = sectionsList[secIdx];
              if (!sec.exams.any((x) => x.id == exam.id)) {
                sectionsList[secIdx] = CourseSectionModel(
                  id: sec.id,
                  title: sec.title,
                  sortOrder: sec.sortOrder,
                  items: sec.items,
                  exams: [
                    ...sec.exams,
                    exam.copyWith(sectionTitle: sec.title),
                  ],
                );
              }
              continue;
            }
          }
          rootExamsList.add(exam);
        }
      }
    }

    if (sectionsList.isEmpty && lessonsList.isNotEmpty) {
      sectionsList = [
        CourseSectionModel(
          id: 0,
          title: 'المنهج الدراسي',
          sortOrder: 1,
          items: lessonsList,
          exams: rootExamsList,
        ),
      ];
    }

    return CourseCurriculumModel(
      sections: sectionsList,
      lessons: lessonsList,
      rootExams: rootExamsList,
    );
  }
}

class CourseModel extends Course {
  final List<CourseSectionModel> sections;
  final List<LessonModel>? lessons;
  final List<ExamModel> rootExams;
  final LessonModel? currentLesson;
  final List<String> outcomes;
  final String? instructorBio;
  final String? badge;

  const CourseModel({
    required super.id,
    required super.title,
    super.description,
    super.instructorName,
    super.price,
    super.isPurchased,
    super.thumbnailUrl,
    super.rating,
    super.studentsCount,
    super.categoryName,
    super.categoryId,
    super.gradeLevelId,
    super.progressPercent,
    super.mustPassQuiz = false,
    this.sections = const [],
    this.lessons,
    this.rootExams = const [],
    this.currentLesson,
    this.outcomes = const [],
    this.instructorBio,
    this.badge,
  }) : super(currentLesson: currentLesson);

  CourseModel copyWith({
    int? id,
    String? title,
    String? description,
    String? instructorName,
    double? price,
    bool? isPurchased,
    String? thumbnailUrl,
    double? rating,
    int? studentsCount,
    String? categoryName,
    int? categoryId,
    int? gradeLevelId,
    double? progressPercent,
    bool? mustPassQuiz,
    List<CourseSectionModel>? sections,
    List<LessonModel>? lessons,
    List<ExamModel>? rootExams,
    LessonModel? currentLesson,
    List<String>? outcomes,
    String? instructorBio,
    String? badge,
  }) {
    return CourseModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      instructorName: instructorName ?? this.instructorName,
      price: price ?? this.price,
      isPurchased: isPurchased ?? this.isPurchased,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      rating: rating ?? this.rating,
      studentsCount: studentsCount ?? this.studentsCount,
      categoryName: categoryName ?? this.categoryName,
      categoryId: categoryId ?? this.categoryId,
      gradeLevelId: gradeLevelId ?? this.gradeLevelId,
      progressPercent: progressPercent ?? this.progressPercent,
      mustPassQuiz: mustPassQuiz ?? this.mustPassQuiz,
      sections: sections ?? this.sections,
      lessons: lessons ?? this.lessons,
      rootExams: rootExams ?? this.rootExams,
      currentLesson: currentLesson ?? this.currentLesson,
      outcomes: outcomes ?? this.outcomes,
      instructorBio: instructorBio ?? this.instructorBio,
      badge: badge ?? this.badge,
    );
  }

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> data = json;
    if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
      data = data['data'] as Map<String, dynamic>;
    }

    final dynamic rawSections = json['sections'] ?? data['sections'];
    final dynamic rawLessons = json['lessons'] ?? data['lessons'] ?? data['course_lessons'];
    final dynamic rawExams = json['exams'] ?? data['exams'];
    final dynamic rawCurrentLesson = json['current_lesson'] ?? data['current_lesson'];

    Map<String, dynamic> courseData = data;
    if (data.containsKey('course') && data['course'] is Map<String, dynamic>) {
      courseData = data['course'] as Map<String, dynamic>;
    }

    String? instructor;
    String? bio;
    if (courseData.containsKey('teacher') && courseData['teacher'] is Map) {
      instructor = courseData['teacher']['name']?.toString();
      bio = courseData['teacher']['bio']?.toString();
    } else if (courseData.containsKey('instructor') && courseData['instructor'] is Map) {
      instructor = courseData['instructor']['name']?.toString();
      bio = courseData['instructor']['bio']?.toString();
    } else {
      instructor = courseData['instructor_name']?.toString();
    }

    String? category;
    if (courseData.containsKey('category') && courseData['category'] is Map) {
      category = courseData['category']['name']?.toString();
    } else {
      category = courseData['category_name']?.toString();
    }

    double parsedPrice = 0.0;
    if (courseData['price'] != null) {
      parsedPrice = double.tryParse(courseData['price'].toString()) ?? 0.0;
    } else if (courseData['cost'] != null) {
      parsedPrice = double.tryParse(courseData['cost'].toString()) ?? 0.0;
    } else if (courseData['amount'] != null) {
      parsedPrice = double.tryParse(courseData['amount'].toString()) ?? 0.0;
    }

    // Check enrollment object from API
    double progress = 0.0;
    bool isEnrolled = false;
    if (courseData['enrollment'] != null && courseData['enrollment'] is Map) {
      isEnrolled = true;
      progress = (courseData['enrollment']['progress_percent'] as num?)?.toDouble() ?? 0.0;
    } else if (data['enrollment'] != null && data['enrollment'] is Map) {
      isEnrolled = true;
      progress = (data['enrollment']['progress_percent'] as num?)?.toDouble() ?? 0.0;
    } else if (courseData['progress_percent'] != null) {
      progress = (courseData['progress_percent'] as num?)?.toDouble() ?? 0.0;
    } else if (courseData['progress'] != null) {
      progress = (courseData['progress'] as num?)?.toDouble() ?? 0.0;
    }

    final bool isPurchasedFlag = isEnrolled ||
        courseData['is_purchased'] == true ||
        courseData['is_subscribed'] == true ||
        courseData['purchased'] == 1 ||
        courseData['purchased'] == true ||
        courseData['subscribed'] == 1 ||
        courseData['subscribed'] == true ||
        (courseData['is_free'] == true) ||
        (parsedPrice <= 0 && courseData.containsKey('price'));

    // 1. Parse sections (preserving server order / sort order)
    List<CourseSectionModel> sectionsList = [];
    if (rawSections != null && rawSections is List) {
      sectionsList = rawSections
          .whereType<Map<String, dynamic>>()
          .map((item) => CourseSectionModel.fromJson(item))
          .toList();
      sectionsList.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    }

    // 2. Parse lessons (preserving server order)
    List<LessonModel>? lessonsList;
    if (rawLessons != null && rawLessons is List) {
      lessonsList = rawLessons
          .whereType<Map<String, dynamic>>()
          .map((item) => LessonModel.fromJson(item))
          .toList();
    } else if (sectionsList.isNotEmpty) {
      // Synthesize lessons for backwards compatibility with any screen reading course.lessons
      lessonsList = sectionsList.expand((s) => s.items).toList();
    }

    // 3. Parse root exams (exams without a section)
    List<ExamModel> rootExamsList = [];
    if (rawExams != null && rawExams is List) {
      for (final e in rawExams) {
        if (e is Map<String, dynamic>) {
          final exam = ExamModel.fromJson(e);
          if (exam.sectionId != null &&
              exam.sectionId != 0 &&
              sectionsList.isNotEmpty) {
            final secIdx =
                sectionsList.indexWhere((s) => s.id == exam.sectionId);
            if (secIdx != -1) {
              final sec = sectionsList[secIdx];
              if (!sec.exams.any((x) => x.id == exam.id)) {
                sectionsList[secIdx] = CourseSectionModel(
                  id: sec.id,
                  title: sec.title,
                  sortOrder: sec.sortOrder,
                  items: sec.items,
                  exams: [
                    ...sec.exams,
                    exam.copyWith(sectionTitle: sec.title),
                  ],
                );
              }
              continue;
            }
          }
          rootExamsList.add(exam);
        }
      }
    }

    // 4. Backward compatibility: if course has only lessons or no sections, wrap in single section
    if (sectionsList.isEmpty && lessonsList != null && lessonsList.isNotEmpty) {
      sectionsList = [
        CourseSectionModel(
          id: 0,
          title: 'المنهج الدراسي',
          sortOrder: 1,
          items: lessonsList,
          exams: rootExamsList,
        ),
      ];
    }

    // 5. Parse current_lesson or determine after ordering sections
    LessonModel? currentLessonModel;
    if (rawCurrentLesson is Map<String, dynamic>) {
      currentLessonModel = LessonModel.fromJson(rawCurrentLesson);
    } else if (data['enrollment'] is Map && (data['enrollment'] as Map)['current_lesson'] is Map) {
      currentLessonModel = LessonModel.fromJson((data['enrollment'] as Map)['current_lesson'] as Map<String, dynamic>);
    } else if (courseData['current_lesson'] is Map) {
      currentLessonModel = LessonModel.fromJson(courseData['current_lesson'] as Map<String, dynamic>);
    }

    // If not returned by server, determine current lesson after ordering sections
    if (currentLessonModel == null) {
      for (final section in sectionsList) {
        for (final item in section.items) {
          if (!item.isCompleted && !item.isLocked) {
            currentLessonModel = item;
            break;
          }
        }
        if (currentLessonModel != null) break;
      }
      if (currentLessonModel == null && lessonsList != null && lessonsList.isNotEmpty) {
        currentLessonModel = lessonsList.first;
      }
    }

    List<String> outcomesList = [];
    if (courseData['outcomes'] is List) {
      outcomesList = (courseData['outcomes'] as List)
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }

    final thumbnail = courseData['cover_url']?.toString() ??
        courseData['thumbnail_url']?.toString() ??
        courseData['image_url']?.toString() ??
        courseData['image']?.toString();

    final bool mustPassQuiz = courseData['must_pass_quiz'] == true ||
        courseData['must_pass_quiz'] == 1 ||
        data['must_pass_quiz'] == true ||
        data['must_pass_quiz'] == 1;

    return CourseModel(
      id: int.tryParse(courseData['id']?.toString() ?? '0') ?? 0,
      title: courseData['title']?.toString() ?? courseData['name']?.toString() ?? '',
      description: courseData['description']?.toString() ?? courseData['summary']?.toString(),
      instructorName: instructor ?? 'أستاذ المادة',
      instructorBio: bio,
      price: parsedPrice,
      isPurchased: isPurchasedFlag,
      thumbnailUrl: thumbnail,
      rating: double.tryParse(courseData['rating']?.toString() ?? '') ?? 4.8,
      studentsCount: int.tryParse(courseData['students_count']?.toString() ?? '0') ?? 0,
      categoryName: category,
      categoryId: int.tryParse(courseData['category_id']?.toString() ??
          (courseData['category'] is Map ? courseData['category']['id']?.toString() ?? '' : '')),
      gradeLevelId: int.tryParse(courseData['grade_level_id']?.toString() ??
          (courseData['grade_level'] is Map ? courseData['grade_level']['id']?.toString() ?? '' : '')),
      progressPercent: progress,
      mustPassQuiz: mustPassQuiz,
      sections: sectionsList,
      lessons: lessonsList,
      rootExams: rootExamsList,
      currentLesson: currentLessonModel,
      outcomes: outcomesList,
      badge: courseData['badge']?.toString(),
    );
  }
}

class LessonModel extends Lesson {
  final String? videoMessage;
  final double watchPercent;
  final int? quizId;
  final String? quizTitle;
  final bool isPreview;
  final bool isQuizLocked;
  final String? quizReason;
  final bool isQuizAnswered;
  final bool isQuizPassed;
  final double? quizBestScore;
  final List<dynamic> attachments;
  final bool contentLocked;
  final String? lockReason;
  final DateTime? parsedStartsAt;
  final DateTime? parsedEndsAt;

  String? get videoReason => lockReason;

  const LessonModel({
    required super.id,
    required super.title,
    super.description,
    super.order,
    super.durationMinutes,
    super.isLocked,
    super.isCompleted,
    super.videoUrl,
    super.hasQuiz,
    super.isQuizUnlocked,
    super.note,
    super.sectionId,
    super.kind = 'video',
    super.startsAt,
    super.endsAt,
    this.videoMessage,
    this.watchPercent = 0.0,
    this.quizId,
    this.quizTitle,
    this.isPreview = false,
    this.isQuizLocked = false,
    this.quizReason,
    this.isQuizAnswered = false,
    this.isQuizPassed = false,
    this.quizBestScore,
    this.attachments = const [],
    this.contentLocked = false,
    this.lockReason,
    this.parsedStartsAt,
    this.parsedEndsAt,
  });

  factory LessonModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> data = json;
    final dynamic rootNote = json['note'];

    if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
      data = data['data'] as Map<String, dynamic>;
    }
    if (data.containsKey('lesson') && data['lesson'] is Map<String, dynamic>) {
      data = data['lesson'] as Map<String, dynamic>;
    }

    // Kind extraction: 'video' or 'quiz' (empty/null treated as 'video')
    final String rawKind =
        (data['kind'] ?? data['type'])?.toString().trim().toLowerCase() ?? '';
    final String kind = rawKind == 'quiz' ? 'quiz' : 'video';

    final int? sectionId = int.tryParse(data['section_id']?.toString() ?? '');

    // Dates extraction
    final String? startsAt = data['starts_at']?.toString();
    final String? endsAt = data['ends_at']?.toString();
    DateTime? parsedStartsAt;
    if (startsAt != null && startsAt.isNotEmpty) {
      parsedStartsAt = DateTime.tryParse(startsAt);
    }
    DateTime? parsedEndsAt;
    if (endsAt != null && endsAt.isNotEmpty) {
      parsedEndsAt = DateTime.tryParse(endsAt);
    }

    // Helper to extract clean URL from potential <iframe> tag
    String? cleanRawUrl(String? raw) {
      if (raw == null) return null;
      var clean = raw.trim();
      if (clean.contains('<iframe')) {
        final match =
            RegExp(r'src="([^"]+)"', caseSensitive: false).firstMatch(clean) ??
                RegExp(r"src='([^']+)'", caseSensitive: false).firstMatch(clean);
        if (match != null && match.groupCount >= 1) {
          clean = match.group(1)!;
        }
      }
      return clean.replaceAll('&amp;', '&');
    }

    // Video extraction: quiz lessons always return null for videoUrl
    String? videoUrl;
    if (kind != 'quiz') {
      if (data['video'] is Map) {
        final v = data['video'] as Map;
        videoUrl = cleanRawUrl(
          v['embed_url']?.toString() ??
              v['player_embed_url']?.toString() ??
              v['player_url']?.toString() ??
              v['iframe']?.toString() ??
              v['url']?.toString() ??
              v['link']?.toString() ??
              v['uri']?.toString(),
        );

        final hash = v['hash']?.toString() ??
            v['h']?.toString() ??
            v['privacy_hash']?.toString();
        if (videoUrl != null && hash != null && !videoUrl.contains('h=')) {
          final sep = videoUrl.contains('?') ? '&' : '?';
          videoUrl = '$videoUrl${sep}h=$hash';
        }
      } else {
        videoUrl = cleanRawUrl(
          data['embed_url']?.toString() ??
              data['player_embed_url']?.toString() ??
              data['player_url']?.toString() ??
              data['video_url']?.toString() ??
              data['video']?.toString() ??
              data['url']?.toString() ??
              data['external_url']?.toString() ??
              data['link']?.toString(),
        );

        final hash = data['hash']?.toString() ??
            data['video_hash']?.toString() ??
            data['h']?.toString() ??
            data['privacy_hash']?.toString();
        if (videoUrl != null && hash != null && !videoUrl.contains('h=')) {
          final sep = videoUrl.contains('?') ? '&' : '?';
          videoUrl = '$videoUrl${sep}h=$hash';
        }
      }
    }

    // Access extraction
    bool isLocked = false;
    bool contentLocked = false;
    bool videoLocked = false;
    String? videoMsg;
    String? lockReason;
    bool isCompleted = false;
    double watchPercent = 0.0;

    if (data['access'] is Map) {
      final acc = data['access'] as Map;
      contentLocked = acc['content_locked'] == true;
      videoLocked = acc['video_locked'] == true;
      isLocked = contentLocked || videoLocked;
      videoMsg = acc['video_message']?.toString();
      lockReason = acc['video_reason']?.toString() ??
          acc['reason']?.toString() ??
          acc['lock_reason']?.toString();
      isCompleted = acc['is_complete'] == true || acc['is_completed'] == true;
      watchPercent = (acc['watch_percent'] as num?)?.toDouble() ?? 0.0;
    } else {
      contentLocked = data['content_locked'] == true;
      videoLocked = data['video_locked'] == true;
      isLocked = contentLocked ||
          videoLocked ||
          data['is_locked'] == true ||
          data['locked'] == 1 ||
          data['locked'] == true;
      videoMsg = data['video_message']?.toString() ?? data['lock_message']?.toString();
      lockReason = data['video_reason']?.toString() ?? data['reason']?.toString();
      isCompleted = data['is_completed'] == true ||
          data['completed'] == 1 ||
          data['completed'] == true;
      watchPercent = (data['watch_percent'] as num?)?.toDouble() ?? 0.0;
    }

    // Date-based locking checks
    final now = DateTime.now();
    if (parsedStartsAt != null && now.isBefore(parsedStartsAt)) {
      isLocked = true;
      contentLocked = true;
      lockReason ??= LockReasonHelper.notStarted;
      videoMsg ??= LockReasonHelper.getReasonArabicMessage(lockReason);
    } else if (parsedEndsAt != null && now.isAfter(parsedEndsAt)) {
      isLocked = true;
      contentLocked = true;
      lockReason ??= LockReasonHelper.ended;
      videoMsg ??= LockReasonHelper.getReasonArabicMessage(lockReason);
    }

    if (videoMsg == null && lockReason != null) {
      videoMsg = LockReasonHelper.getReasonArabicMessage(lockReason);
    }

    // Quiz / Exam extraction
    bool hasQuiz = kind == 'quiz';
    int? quizId;
    String? quizTitle;
    bool isQuizLocked = false;
    String? quizReason;
    bool isQuizAnswered = false;
    bool isQuizPassed = false;
    double? quizBestScore;

    final examRaw = data['quiz'] ?? data['exam'] ?? data['lesson_quiz'];
    if (examRaw is Map) {
      final q = examRaw;
      hasQuiz = true;
      quizId = int.tryParse(q['id']?.toString() ?? '');
      quizTitle = q['title']?.toString() ?? q['name']?.toString();
      isQuizLocked = q['locked'] == true;
      quizReason = q['reason']?.toString();
      isQuizAnswered = q['answered'] == true;
      isQuizPassed = q['passed'] == true;
      quizBestScore = (q['best_score'] as num?)?.toDouble() ??
          (q['score'] as num?)?.toDouble();
    } else if (examRaw is int ||
        (examRaw is String && int.tryParse(examRaw) != null)) {
      hasQuiz = true;
      quizId = int.tryParse(examRaw.toString());
      quizTitle = data['quiz_title']?.toString() ??
          data['exam_title']?.toString();
    } else if (data['quizzes'] is List && (data['quizzes'] as List).isNotEmpty) {
      final first = (data['quizzes'] as List).first;
      if (first is Map) {
        hasQuiz = true;
        quizId = int.tryParse(first['id']?.toString() ?? '');
        quizTitle = first['title']?.toString() ?? first['name']?.toString();
      } else if (first is int) {
        hasQuiz = true;
        quizId = first;
      }
    } else if (data['exams'] is List && (data['exams'] as List).isNotEmpty) {
      final first = (data['exams'] as List).first;
      if (first is Map) {
        hasQuiz = true;
        quizId = int.tryParse(first['id']?.toString() ?? '');
        quizTitle = first['title']?.toString() ?? first['name']?.toString();
      } else if (first is int) {
        hasQuiz = true;
        quizId = first;
      }
    } else if (data['has_quiz'] == true ||
        data['has_exam'] == true ||
        data['quiz_id'] != null ||
        data['exam_id'] != null) {
      hasQuiz = true;
      quizId = int.tryParse(
          (data['quiz_id'] ?? data['exam_id'])?.toString() ?? '');
      quizTitle = data['quiz_title']?.toString() ??
          data['exam_title']?.toString();
    }

    if (kind == 'quiz') {
      quizId ??= int.tryParse(data['id']?.toString() ?? '');
      quizTitle ??= data['title']?.toString() ?? data['name']?.toString();
      isQuizLocked = isLocked;
      quizReason ??= lockReason;
    }

    // Note extraction
    String? noteStr;
    final noteObj = rootNote ?? data['note'];
    if (noteObj is Map) {
      noteStr = noteObj['body']?.toString();
    } else if (noteObj is String) {
      noteStr = noteObj;
    }

    // Duration extraction
    int duration = 0;
    if (data['duration_seconds'] != null) {
      final sec = int.tryParse(data['duration_seconds'].toString()) ?? 0;
      duration = (sec / 60).round();
    } else if (data['duration_minutes'] != null) {
      duration = int.tryParse(data['duration_minutes'].toString()) ?? 0;
    } else if (data['duration'] != null) {
      duration = int.tryParse(data['duration'].toString()) ?? 0;
    }

    final isPreview = data['is_preview'] == true || data['is_preview'] == 1;

    // Description & Attachments handling:
    // "الوصف بقى null والمرفقات فاضية لما المحتوى مقفول. الشاشة القديمة ما تعرضش وصف درس مقفول."
    // "درس quiz: video ترجع null، والمرفقات فاضية، والوصف يتقفل مع المحتوى."
    String? description =
        data['description']?.toString() ?? data['content']?.toString();
    List<dynamic> attachments =
        data['attachments'] is List ? (data['attachments'] as List) : const [];

    if (isLocked || contentLocked) {
      description = null;
      attachments = const [];
    }
    if (kind == 'quiz') {
      attachments = const [];
      if (isLocked || contentLocked) {
        description = null;
      }
    }

    return LessonModel(
      id: int.tryParse(data['id']?.toString() ?? '0') ?? 0,
      title: data['title']?.toString() ??
          data['name']?.toString() ??
          data['lesson_title']?.toString() ??
          '',
      description: description,
      order: int.tryParse(data['position']?.toString() ??
              data['order']?.toString() ??
              data['lesson_order']?.toString() ??
              '1') ??
          1,
      durationMinutes: duration,
      isLocked: isLocked,
      isCompleted: isCompleted,
      videoUrl: videoUrl,
      hasQuiz: hasQuiz,
      isQuizUnlocked: hasQuiz && !isQuizLocked,
      note: noteStr,
      sectionId: sectionId,
      kind: kind,
      startsAt: startsAt,
      endsAt: endsAt,
      videoMessage: videoMsg,
      watchPercent: watchPercent,
      quizId: quizId,
      quizTitle: quizTitle,
      isPreview: isPreview,
      isQuizLocked: isQuizLocked,
      quizReason: quizReason,
      isQuizAnswered: isQuizAnswered,
      isQuizPassed: isQuizPassed,
      quizBestScore: quizBestScore,
      attachments: attachments,
      contentLocked: contentLocked,
      lockReason: lockReason,
      parsedStartsAt: parsedStartsAt,
      parsedEndsAt: parsedEndsAt,
    );
  }
}
