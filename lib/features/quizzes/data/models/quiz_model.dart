class ChoiceModel {
  final int id;
  final String body;
  final String? imageUrl;

  const ChoiceModel({
    required this.id,
    String? body,
    String? text,
    this.imageUrl,
  }) : body = body ?? text ?? '';

  /// Backward-compatibility getter
  String get text => body;
  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;
  bool get hasText => body.trim().isNotEmpty;

  factory ChoiceModel.fromJson(Map<String, dynamic> json) {
    return ChoiceModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      body: json['body']?.toString() ??
          json['text']?.toString() ??
          json['title']?.toString() ??
          '',
      imageUrl: json['image_url']?.toString() ?? json['image']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'body': body,
      'image_url': imageUrl,
    };
  }
}

class QuestionModel {
  final int id;
  final String type; // 'mcq' | 'true_false' | 'fill_blanks'
  final String body;
  final String? imageUrl;
  final int blanksCount;
  final int points;
  final List<ChoiceModel> choices;

  const QuestionModel({
    required this.id,
    this.type = 'mcq',
    String? body,
    String? text,
    this.imageUrl,
    this.blanksCount = 0,
    this.points = 1,
    this.choices = const [],
  }) : body = body ?? text ?? '';

  /// Backward-compatibility getter
  String get text => body;
  bool get isMcq => type == 'mcq';
  bool get isTrueFalse => type == 'true_false';
  bool get isFillBlanks => type == 'fill_blanks';
  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    final rawType = json['type']?.toString().trim().toLowerCase();
    final String type;
    if (rawType == 'true_false' || rawType == 'truefalse' || rawType == 'tf') {
      type = 'true_false';
    } else if (rawType == 'fill_blanks' || rawType == 'fillblanks' || rawType == 'blanks') {
      type = 'fill_blanks';
    } else {
      type = 'mcq';
    }

    List<ChoiceModel> choicesList = [];
    if (json.containsKey('choices') && json['choices'] is List) {
      choicesList = (json['choices'] as List)
          .whereType<Map>()
          .map((item) => ChoiceModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } else if (json.containsKey('options') && json['options'] is List) {
      choicesList = (json['options'] as List)
          .whereType<Map>()
          .map((item) => ChoiceModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    return QuestionModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      type: type,
      body: json['body']?.toString() ??
          json['text']?.toString() ??
          json['question']?.toString() ??
          '',
      imageUrl: json['image_url']?.toString() ?? json['image']?.toString(),
      blanksCount: int.tryParse(json['blanks_count']?.toString() ?? '0') ?? 0,
      points: int.tryParse(json['points']?.toString() ?? '1') ?? 1,
      choices: choicesList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'body': body,
      'image_url': imageUrl,
      'blanks_count': blanksCount,
      'points': points,
      'choices': choices.map((c) => c.toJson()).toList(),
    };
  }
}

class QuizModel {
  final int id;
  final String title;
  final int durationMinutes;
  final int totalPoints;
  final int passingScore;
  final List<QuestionModel> questions;

  const QuizModel({
    required this.id,
    required this.title,
    this.durationMinutes = 10,
    this.totalPoints = 10,
    this.passingScore = 50,
    this.questions = const [],
  });

  factory QuizModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> data = json;
    if (data.containsKey('data') && data['data'] is Map) {
      data = Map<String, dynamic>.from(data['data'] as Map);
    }
    if (data.containsKey('quiz') && data['quiz'] is Map) {
      data = Map<String, dynamic>.from(data['quiz'] as Map);
    }

    List<QuestionModel> questionsList = [];
    final rawQuestions = data['questions'] ??
        (json['quiz'] is Map ? json['quiz']['questions'] : null) ??
        (json['data'] is Map ? json['data']['questions'] : null) ??
        json['questions'];
    if (rawQuestions is List) {
      questionsList = rawQuestions
          .whereType<Map>()
          .map((item) => QuestionModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    int duration = 10;
    if (data['duration_seconds'] != null) {
      duration = (int.tryParse(data['duration_seconds'].toString()) ?? 600) ~/ 60;
    } else if (data['duration_minutes'] != null) {
      duration = int.tryParse(data['duration_minutes'].toString()) ?? 10;
    }

    return QuizModel(
      id: int.tryParse(data['id']?.toString() ?? '0') ?? 0,
      title: data['title']?.toString() ?? 'اختبار تقييمي',
      durationMinutes: duration > 0 ? duration : 10,
      totalPoints: int.tryParse(data['total_points']?.toString() ??
              questionsList.length.toString()) ??
          questionsList.length,
      passingScore: int.tryParse(data['passing_score']?.toString() ?? '50') ?? 50,
      questions: questionsList,
    );
  }
}

class QuestionReviewModel {
  final int questionId;
  final String question;
  final int choiceId;
  final bool isCorrect;
  final int correctChoiceId;

  const QuestionReviewModel({
    required this.questionId,
    required this.question,
    required this.choiceId,
    required this.isCorrect,
    required this.correctChoiceId,
  });

  factory QuestionReviewModel.fromJson(Map<String, dynamic> json) {
    return QuestionReviewModel(
      questionId: int.tryParse(json['question_id']?.toString() ?? '0') ?? 0,
      question: json['question']?.toString() ?? '',
      choiceId: int.tryParse(json['choice_id']?.toString() ?? '0') ?? 0,
      isCorrect: json['is_correct'] == true,
      correctChoiceId: int.tryParse(json['correct_choice_id']?.toString() ?? '0') ?? 0,
    );
  }
}

class QuizNextLessonModel {
  final int id;
  final String title;
  final int position;
  final String kind;
  final int? sectionId;

  const QuizNextLessonModel({
    required this.id,
    required this.title,
    required this.position,
    this.kind = 'video',
    this.sectionId,
  });

  bool get isQuiz => kind == 'quiz';
  bool get isVideo => kind != 'quiz';

  factory QuizNextLessonModel.fromJson(Map<String, dynamic> json) {
    final rawKind =
        (json['kind'] ?? json['type'])?.toString().trim().toLowerCase() ?? '';
    final kind = rawKind == 'quiz' ? 'quiz' : 'video';

    return QuizNextLessonModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? '',
      position: int.tryParse(json['position']?.toString() ?? '1') ?? 1,
      kind: kind,
      sectionId: int.tryParse(json['section_id']?.toString() ?? ''),
    );
  }
}

class QuizResultModel {
  final double score;
  final double totalScore;
  final double percentage;
  final bool isPassed;
  final String? message;
  final int correctCount;
  final int wrongCount;
  final QuizNextLessonModel? nextLesson;
  final List<QuestionReviewModel> reviews;

  const QuizResultModel({
    required this.score,
    required this.totalScore,
    required this.percentage,
    required this.isPassed,
    this.message,
    this.correctCount = 0,
    this.wrongCount = 0,
    this.nextLesson,
    this.reviews = const [],
  });

  factory QuizResultModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> data = json;
    final String? topMessage = json['message']?.toString();

    if (data.containsKey('result') && data['result'] is Map) {
      data = Map<String, dynamic>.from(data['result'] as Map);
    } else if (data.containsKey('data') && data['data'] is Map) {
      data = Map<String, dynamic>.from(data['data'] as Map);
    }

    final percent = (data['score_percent'] as num?)?.toDouble() ??
        (data['percentage'] as num?)?.toDouble() ??
        0.0;

    final correct = (data['correct_count'] as num?)?.toInt() ??
        (data['score'] as num?)?.toInt() ??
        0;

    final wrong = (data['wrong_count'] as num?)?.toInt() ?? 0;
    final total = (correct + wrong) > 0
        ? (correct + wrong).toDouble()
        : ((data['total_score'] as num?)?.toDouble() ??
            (data['total'] as num?)?.toDouble() ??
            1.0);

    final passed = data['passed'] == true ||
        data['is_passed'] == true ||
        percent >= 50.0;

    QuizNextLessonModel? nextL;
    if (data['next_lesson'] is Map) {
      nextL = QuizNextLessonModel.fromJson(
        Map<String, dynamic>.from(data['next_lesson'] as Map),
      );
    }

    List<QuestionReviewModel> reviewList = [];
    final dynamic rawReview = json['review'] ?? data['review'];
    if (rawReview is List) {
      reviewList = rawReview
          .whereType<Map>()
          .map((r) => QuestionReviewModel.fromJson(Map<String, dynamic>.from(r)))
          .toList();
    }

    return QuizResultModel(
      score: correct.toDouble(),
      totalScore: total,
      percentage: percent > 0 ? percent : (total > 0 ? (correct / total) * 100 : 0.0),
      isPassed: passed,
      message: data['message']?.toString() ?? topMessage,
      correctCount: correct,
      wrongCount: wrong,
      nextLesson: nextL,
      reviews: reviewList,
    );
  }
}
