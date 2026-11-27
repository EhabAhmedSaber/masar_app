import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/margin/data/models/margin_model.dart';

class ContinueLearningModel {
  final int courseId;
  final String courseTitle;
  final int? lessonId;
  final String? lessonTitle;
  final double progressPercent;
  final String? instructorName;
  final String? thumbnailUrl;

  const ContinueLearningModel({
    required this.courseId,
    required this.courseTitle,
    this.lessonId,
    this.lessonTitle,
    this.progressPercent = 0.0,
    this.instructorName,
    this.thumbnailUrl,
  });

  factory ContinueLearningModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> courseObj = {};
    if (json['course'] is Map<String, dynamic>) {
      courseObj = json['course'] as Map<String, dynamic>;
    }

    Map<String, dynamic> lessonObj = {};
    if (json['lesson'] is Map<String, dynamic>) {
      lessonObj = json['lesson'] as Map<String, dynamic>;
    }

    final int cId = int.tryParse(courseObj['id']?.toString() ??
            json['course_id']?.toString() ??
            '0') ??
        0;

    final String cTitle = courseObj['title']?.toString() ??
        json['course_title']?.toString() ??
        '';

    final int? lId = int.tryParse(lessonObj['id']?.toString() ??
        json['lesson_id']?.toString() ??
        '');

    final String? lTitle = lessonObj['title']?.toString() ??
        json['lesson_title']?.toString();

    double progress = 0.0;
    if (courseObj['enrollment'] is Map) {
      progress = (courseObj['enrollment']['progress_percent'] as num?)?.toDouble() ?? 0.0;
    } else if (json['progress_percent'] != null) {
      progress = (json['progress_percent'] as num?)?.toDouble() ?? 0.0;
    }

    String? teacher;
    if (courseObj['teacher'] is Map) {
      teacher = courseObj['teacher']['name']?.toString();
    } else {
      teacher = json['instructor_name']?.toString();
    }

    final thumbnail = courseObj['cover_url']?.toString() ??
        json['thumbnail_url']?.toString();

    return ContinueLearningModel(
      courseId: cId,
      courseTitle: cTitle,
      lessonId: lId,
      lessonTitle: lTitle,
      progressPercent: progress,
      instructorName: teacher,
      thumbnailUrl: thumbnail,
    );
  }
}

class TodayExamModel {
  final int id;
  final String title;
  final int? courseId;
  final String? courseTitle;
  final String status; // 'upcoming', 'available', 'completed', etc.
  final int secondsUntilStart;
  final DateTime? startsAt;
  final DateTime? endsAt;

  const TodayExamModel({
    required this.id,
    required this.title,
    this.courseId,
    this.courseTitle,
    this.status = 'available',
    this.secondsUntilStart = 0,
    this.startsAt,
    this.endsAt,
  });

  bool get isUpcoming =>
      status.toLowerCase() == 'upcoming' || secondsUntilStart > 0;

  bool get isAvailable =>
      status.toLowerCase() == 'available' ||
      (!isUpcoming &&
          status.toLowerCase() != 'completed' &&
          status.toLowerCase() != 'missed');

  TodayExamModel copyWith({
    int? id,
    String? title,
    int? courseId,
    String? courseTitle,
    String? status,
    int? secondsUntilStart,
    DateTime? startsAt,
    DateTime? endsAt,
  }) {
    return TodayExamModel(
      id: id ?? this.id,
      title: title ?? this.title,
      courseId: courseId ?? this.courseId,
      courseTitle: courseTitle ?? this.courseTitle,
      status: status ?? this.status,
      secondsUntilStart: secondsUntilStart ?? this.secondsUntilStart,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
    );
  }

  factory TodayExamModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> courseObj = {};
    if (json['course'] is Map) {
      courseObj = Map<String, dynamic>.from(json['course'] as Map);
    }

    final int cId = int.tryParse(courseObj['id']?.toString() ??
            json['course_id']?.toString() ??
            '') ??
        0;
    final String? cTitle =
        courseObj['title']?.toString() ?? json['course_title']?.toString();

    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    return TodayExamModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? 'امتحان اليوم',
      courseId: cId > 0 ? cId : null,
      courseTitle: cTitle,
      status: json['status']?.toString().toLowerCase().trim() ?? 'available',
      secondsUntilStart:
          int.tryParse(json['seconds_until_start']?.toString() ?? '0') ?? 0,
      startsAt: parseDate(json['starts_at'] ?? json['start_at']),
      endsAt: parseDate(json['ends_at'] ?? json['end_at']),
    );
  }
}

class TodayModel {
  final MarginDataModel? margin;
  final TodayExamModel? exam;
  final double walletBalance;
  final CourseModel? offer;

  const TodayModel({
    this.margin,
    this.exam,
    this.walletBalance = 0.0,
    this.offer,
  });

  TodayModel copyWith({
    MarginDataModel? margin,
    TodayExamModel? exam,
    double? walletBalance,
    CourseModel? offer,
    bool clearOffer = false,
  }) {
    return TodayModel(
      margin: margin ?? this.margin,
      exam: exam ?? this.exam,
      walletBalance: walletBalance ?? this.walletBalance,
      offer: clearOffer ? null : (offer ?? this.offer),
    );
  }

  factory TodayModel.fromJson(Map<String, dynamic> json) {
    MarginDataModel? m;
    if (json['margin'] is Map) {
      m = MarginDataModel.fromJson(Map<String, dynamic>.from(json['margin'] as Map));
    }

    TodayExamModel? e;
    if (json['exam'] is Map) {
      e = TodayExamModel.fromJson(Map<String, dynamic>.from(json['exam'] as Map));
    }

    CourseModel? off;
    if (json['offer'] is Map) {
      off = CourseModel.fromJson(Map<String, dynamic>.from(json['offer'] as Map));
    }

    final double balance = (json['wallet_balance'] as num?)?.toDouble() ??
        (json['balance'] as num?)?.toDouble() ??
        0.0;

    return TodayModel(
      margin: m,
      exam: e,
      walletBalance: balance,
      offer: off,
    );
  }
}

class HomeDataModel {
  final String? welcomeMessage;
  final ContinueLearningModel? continueLearning;
  final List<CategoryModel> categories;
  final List<CourseModel> recommendedCourses;
  final TodayModel? today;

  const HomeDataModel({
    this.welcomeMessage,
    this.continueLearning,
    this.categories = const [],
    this.recommendedCourses = const [],
    this.today,
  });

  HomeDataModel copyWith({
    String? welcomeMessage,
    ContinueLearningModel? continueLearning,
    List<CategoryModel>? categories,
    List<CourseModel>? recommendedCourses,
    TodayModel? today,
  }) {
    return HomeDataModel(
      welcomeMessage: welcomeMessage ?? this.welcomeMessage,
      continueLearning: continueLearning ?? this.continueLearning,
      categories: categories ?? this.categories,
      recommendedCourses: recommendedCourses ?? this.recommendedCourses,
      today: today ?? this.today,
    );
  }

  factory HomeDataModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data =
        json.containsKey('data') && json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;

    ContinueLearningModel? continueItem;
    if (data.containsKey('continue_learning') &&
        data['continue_learning'] is Map<String, dynamic>) {
      continueItem = ContinueLearningModel.fromJson(
        data['continue_learning'] as Map<String, dynamic>,
      );
    } else if (data.containsKey('continue') &&
        data['continue'] is Map<String, dynamic>) {
      continueItem = ContinueLearningModel.fromJson(
        data['continue'] as Map<String, dynamic>,
      );
    }

    List<CategoryModel> categoriesList = [];
    if (data.containsKey('categories') && data['categories'] is List) {
      categoriesList = (data['categories'] as List)
          .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    List<CourseModel> coursesList = [];
    if (data.containsKey('recommended_courses') &&
        data['recommended_courses'] is List) {
      coursesList = (data['recommended_courses'] as List)
          .map((item) => CourseModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } else if (data.containsKey('suggested') && data['suggested'] is List) {
      coursesList = (data['suggested'] as List)
          .map((item) => CourseModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } else if (data.containsKey('courses') && data['courses'] is List) {
      coursesList = (data['courses'] as List)
          .map((item) => CourseModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    TodayModel? todayItem;
    if (data.containsKey('today') && data['today'] is Map<String, dynamic>) {
      todayItem = TodayModel.fromJson(data['today'] as Map<String, dynamic>);
    } else if (json.containsKey('today') && json['today'] is Map<String, dynamic>) {
      todayItem = TodayModel.fromJson(json['today'] as Map<String, dynamic>);
    }

    return HomeDataModel(
      welcomeMessage: data['welcome_message']?.toString(),
      continueLearning: continueItem,
      categories: categoriesList,
      recommendedCourses: coursesList,
      today: todayItem,
    );
  }
}
