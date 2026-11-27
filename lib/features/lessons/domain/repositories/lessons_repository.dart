import 'package:masar_app/features/courses/data/models/course_model.dart';

abstract class LessonsRepository {
  Future<LessonModel> getLessonDetails(int lessonId);
  Future<void> openLesson(int lessonId);
  Future<void> saveProgress(int lessonId, int watchPercent);
  Future<void> saveNote(int lessonId, String noteBody);
}
