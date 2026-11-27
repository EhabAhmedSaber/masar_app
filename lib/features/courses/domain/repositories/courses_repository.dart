import 'package:masar_app/features/courses/data/models/course_model.dart';

abstract class CoursesRepository {
  Future<List<CourseModel>> getCourses({
    String? query,
    int? categoryId,
    int? gradeLevelId,
  });

  Future<CourseModel> getCourseDetails(int courseId);

  Future<CourseCurriculumModel> getCourseCurriculum(int courseId);

  Future<Map<String, dynamic>> purchaseCourse(int courseId);
}
