import 'package:masar_app/features/courses/data/models/course_model.dart';

abstract class MyCoursesRepository {
  Future<List<CourseModel>> getMyCourses({required String status});
}
