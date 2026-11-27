class Category {
  final int id;
  final String name;
  final String? icon;
  final int coursesCount;

  const Category({
    required this.id,
    required this.name,
    this.icon,
    this.coursesCount = 0,
  });
}

class Course {
  final int id;
  final String title;
  final String? description;
  final String? instructorName;
  final double price;
  final bool isPurchased;
  final String? thumbnailUrl;
  final double rating;
  final int studentsCount;
  final String? categoryName;
  final int? categoryId;
  final int? gradeLevelId;
  final double progressPercent;
  final Lesson? currentLesson;
  final bool mustPassQuiz;

  const Course({
    required this.id,
    required this.title,
    this.description,
    this.instructorName,
    this.price = 0.0,
    this.isPurchased = false,
    this.thumbnailUrl,
    this.rating = 4.8,
    this.studentsCount = 0,
    this.categoryName,
    this.categoryId,
    this.gradeLevelId,
    this.progressPercent = 0.0,
    this.currentLesson,
    this.mustPassQuiz = false,
  });
}

class CourseSection {
  final int id;
  final String title;
  final int sortOrder;
  final List<Lesson> items;

  const CourseSection({
    required this.id,
    required this.title,
    this.sortOrder = 0,
    this.items = const [],
  });
}

class Lesson {
  final int id;
  final String title;
  final String? description;
  final int order;
  final int durationMinutes;
  final bool isLocked;
  final bool isCompleted;
  final String? videoUrl;
  final bool hasQuiz;
  final bool isQuizUnlocked;
  final String? note;
  final int? sectionId;
  final String kind;
  final String? startsAt;
  final String? endsAt;

  const Lesson({
    required this.id,
    required this.title,
    this.description,
    this.order = 1,
    this.durationMinutes = 0,
    this.isLocked = false,
    this.isCompleted = false,
    this.videoUrl,
    this.hasQuiz = false,
    this.isQuizUnlocked = false,
    this.note,
    this.sectionId,
    this.kind = 'video',
    this.startsAt,
    this.endsAt,
  });

  bool get isQuizKind => kind == 'quiz';
  bool get isVideoKind => kind != 'quiz';
  bool get isContentLocked => isLocked;
}

