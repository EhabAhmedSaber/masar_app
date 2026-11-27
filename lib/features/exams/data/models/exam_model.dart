class ExamModel {
  final int id;
  final String title;
  final String? description;
  final String? courseTitle;
  final int durationMinutes;
  final String status; // available, upcoming, completed, missed
  final DateTime? startAt;
  final DateTime? endAt;
  final int questionsCount;
  final int? quizId;
  final double? score;
  final double? totalScore;
  final double? scorePercent;
  final int? sectionId;
  final String? sectionTitle;
  final double? passingScore;
  final int? durationSeconds;
  final Map<String, dynamic>? attempt;

  const ExamModel({
    required this.id,
    required this.title,
    this.description,
    this.courseTitle,
    this.durationMinutes = 30,
    required this.status,
    this.startAt,
    this.endAt,
    this.questionsCount = 0,
    this.quizId,
    this.score,
    this.totalScore,
    this.scorePercent,
    this.sectionId,
    this.sectionTitle,
    this.passingScore,
    this.durationSeconds,
    this.attempt,
  });

  bool get hasSubmittedAttempt =>
      status == 'completed' ||
      scorePercent != null ||
      (attempt != null &&
          (attempt!['submitted_at'] != null ||
              attempt!['status'] == 'completed' ||
              attempt!['score_percent'] != null));

  bool get isUpcoming {
    if (status == 'upcoming') return true;
    if (startAt != null && DateTime.now().isBefore(startAt!)) return true;
    return false;
  }

  bool get isMissed {
    if (status == 'missed') return true;
    if (endAt != null && DateTime.now().isAfter(endAt!)) return true;
    return false;
  }

  bool get isAvailable => !hasSubmittedAttempt && !isUpcoming && !isMissed;

  ExamModel copyWith({
    int? id,
    String? title,
    String? description,
    String? courseTitle,
    int? durationMinutes,
    String? status,
    DateTime? startAt,
    DateTime? endAt,
    int? questionsCount,
    int? quizId,
    double? score,
    double? totalScore,
    double? scorePercent,
    int? sectionId,
    String? sectionTitle,
    double? passingScore,
    int? durationSeconds,
    Map<String, dynamic>? attempt,
  }) {
    return ExamModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      courseTitle: courseTitle ?? this.courseTitle,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      status: status ?? this.status,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      questionsCount: questionsCount ?? this.questionsCount,
      quizId: quizId ?? this.quizId,
      score: score ?? this.score,
      totalScore: totalScore ?? this.totalScore,
      scorePercent: scorePercent ?? this.scorePercent,
      sectionId: sectionId ?? this.sectionId,
      sectionTitle: sectionTitle ?? this.sectionTitle,
      passingScore: passingScore ?? this.passingScore,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      attempt: attempt ?? this.attempt,
    );
  }

  factory ExamModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    String? course;
    if (json.containsKey('course') && json['course'] is Map) {
      course = json['course']['title']?.toString() ??
          json['course']['name']?.toString();
    } else {
      course = json['course_title']?.toString();
    }

    int? secId;
    String? secTitle;
    if (json['section'] is Map) {
      final s = json['section'] as Map;
      secId = int.tryParse(s['id']?.toString() ?? '');
      secTitle = s['title']?.toString() ?? s['name']?.toString();
    } else {
      secId = int.tryParse(json['section_id']?.toString() ?? '');
      secTitle = json['section_title']?.toString();
    }

    int duration = 30;
    int? durationSecs;
    if (json['duration_seconds'] != null) {
      durationSecs = int.tryParse(json['duration_seconds'].toString());
      if (durationSecs != null) {
        duration = durationSecs ~/ 60;
      }
    } else if (json['duration_minutes'] != null) {
      duration = int.tryParse(json['duration_minutes'].toString()) ?? 30;
      durationSecs = duration * 60;
    } else if (json['duration'] != null) {
      duration = int.tryParse(json['duration'].toString()) ?? 30;
      durationSecs = duration * 60;
    }

    double? scoreVal;
    double? totalVal;
    double? percentVal;
    Map<String, dynamic>? attemptMap;

    if (json['attempt'] is Map) {
      attemptMap = Map<String, dynamic>.from(json['attempt'] as Map);
      percentVal = (attemptMap['score_percent'] as num?)?.toDouble() ??
          double.tryParse(attemptMap['score_percent']?.toString() ?? '');
      scoreVal = (attemptMap['correct_count'] as num?)?.toDouble() ??
          (attemptMap['score'] as num?)?.toDouble() ??
          double.tryParse(attemptMap['score']?.toString() ?? '');
      totalVal = (attemptMap['questions_count'] as num?)?.toDouble() ??
          (attemptMap['total_score'] as num?)?.toDouble() ??
          double.tryParse(attemptMap['total_score']?.toString() ?? '');
    } else {
      scoreVal = (json['score'] as num?)?.toDouble();
      totalVal = (json['total_score'] as num?)?.toDouble();
      percentVal = (json['score_percent'] as num?)?.toDouble();
    }

    final quizIdVal = int.tryParse(json['quiz_id']?.toString() ?? '');
    final double? passScore = (json['passing_score'] as num?)?.toDouble() ??
        double.tryParse(json['passing_score']?.toString() ?? '');

    final parsedStart =
        parseDate(json['starts_at'] ?? json['start_at'] ?? json['start_date']);
    final parsedEnd =
        parseDate(json['ends_at'] ?? json['end_at'] ?? json['end_date']);

    String statusVal = json['status']?.toString().toLowerCase() ?? 'available';
    final now = DateTime.now();

    final bool isCompletedAttempt = percentVal != null ||
        (attemptMap != null &&
            (attemptMap['submitted_at'] != null ||
                attemptMap['status'] == 'completed' ||
                attemptMap['score_percent'] != null));

    if (isCompletedAttempt) {
      statusVal = 'completed';
    } else if (statusVal == 'available' || statusVal.isEmpty) {
      if (parsedStart != null && now.isBefore(parsedStart)) {
        statusVal = 'upcoming';
      } else if (parsedEnd != null && now.isAfter(parsedEnd)) {
        statusVal = 'missed';
      } else {
        statusVal = 'available';
      }
    }

    return ExamModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      courseTitle: course,
      durationMinutes: duration > 0 ? duration : 30,
      durationSeconds: durationSecs,
      status: statusVal,
      startAt: parsedStart,
      endAt: parsedEnd,
      questionsCount:
          int.tryParse(json['questions_count']?.toString() ?? '0') ?? 0,
      quizId: quizIdVal,
      score: scoreVal,
      totalScore: totalVal,
      scorePercent: percentVal,
      sectionId: secId,
      sectionTitle: secTitle,
      passingScore: passScore,
      attempt: attemptMap,
    );
  }
}

class ExamStartResponseModel {
  final int attemptId;
  final DateTime? startedAt;
  final ExamModel? exam;
  final Map<String, dynamic>? quiz;

  const ExamStartResponseModel({
    required this.attemptId,
    this.startedAt,
    this.exam,
    this.quiz,
  });

  factory ExamStartResponseModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> data = json;
    if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
      data = data['data'] as Map<String, dynamic>;
    }

    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    ExamModel? examModel;
    if (data['exam'] is Map<String, dynamic>) {
      examModel = ExamModel.fromJson(data['exam'] as Map<String, dynamic>);
    }

    Map<String, dynamic>? quizMap;
    if (data['quiz'] is Map<String, dynamic>) {
      quizMap = data['quiz'] as Map<String, dynamic>;
    }

    return ExamStartResponseModel(
      attemptId: int.tryParse(data['attempt_id']?.toString() ??
              data['id']?.toString() ??
              '0') ??
          0,
      startedAt: parseDate(data['started_at'] ?? data['start_at']),
      exam: examModel,
      quiz: quizMap,
    );
  }
}
