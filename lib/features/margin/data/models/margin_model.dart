class MarginItemModel {
  final int id;
  final String question;
  final String? imageUrl;
  final String? yourAnswer;
  final String? correctAnswer;
  final int lessonId;
  final String lessonTitle;
  final int? courseId;
  final String? courseTitle;
  final String? quizTitle;
  final DateTime? answeredAt;

  const MarginItemModel({
    required this.id,
    required this.question,
    this.imageUrl,
    this.yourAnswer,
    this.correctAnswer,
    required this.lessonId,
    required this.lessonTitle,
    this.courseId,
    this.courseTitle,
    this.quizTitle,
    this.answeredAt,
  });

  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  factory MarginItemModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> lessonObj = {};
    if (json['lesson'] is Map) {
      lessonObj = Map<String, dynamic>.from(json['lesson'] as Map);
    }

    Map<String, dynamic> courseObj = {};
    if (json['course'] is Map) {
      courseObj = Map<String, dynamic>.from(json['course'] as Map);
    }

    final int lId = int.tryParse(json['lesson_id']?.toString() ??
            lessonObj['id']?.toString() ??
            '0') ??
        0;

    final String lTitle = json['lesson_title']?.toString() ??
        lessonObj['title']?.toString() ??
        'الحصة';

    final int? cId = int.tryParse(json['course_id']?.toString() ??
        courseObj['id']?.toString() ??
        '');

    final String? cTitle = json['course_title']?.toString() ??
        courseObj['title']?.toString();

    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    return MarginItemModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      question: json['question']?.toString() ??
          json['body']?.toString() ??
          json['text']?.toString() ??
          '',
      imageUrl: json['image_url']?.toString() ?? json['image']?.toString(),
      yourAnswer: json['your_answer']?.toString() ??
          json['user_answer']?.toString() ??
          json['answer']?.toString(),
      correctAnswer: json['correct_answer']?.toString() ??
          json['right_answer']?.toString(),
      lessonId: lId,
      lessonTitle: lTitle,
      courseId: cId,
      courseTitle: cTitle,
      quizTitle: json['quiz_title']?.toString() ?? json['quiz']?['title']?.toString(),
      answeredAt: parseDate(json['answered_at'] ?? json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': question,
      'image_url': imageUrl,
      'your_answer': yourAnswer,
      'correct_answer': correctAnswer,
      'lesson_id': lessonId,
      'lesson_title': lessonTitle,
      'course_id': courseId,
      'course_title': courseTitle,
      'quiz_title': quizTitle,
      'answered_at': answeredAt?.toIso8601String(),
    };
  }
}

class MarginDataModel {
  final int count;
  final List<MarginItemModel> items;

  const MarginDataModel({
    this.count = 0,
    this.items = const [],
  });

  factory MarginDataModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data =
        json.containsKey('data') && json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;

    final rawList = data['items'] ?? data['margin'] ?? data['mistakes'];
    final List<MarginItemModel> parsedItems = [];

    if (rawList is List) {
      parsedItems.addAll(
        rawList
            .whereType<Map>()
            .map((item) => MarginItemModel.fromJson(Map<String, dynamic>.from(item))),
      );
    }

    final int c = int.tryParse(data['count']?.toString() ?? '') ?? parsedItems.length;

    return MarginDataModel(
      count: c,
      items: parsedItems,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'count': count,
      'items': items.map((e) => e.toJson()).toList(),
    };
  }
}
