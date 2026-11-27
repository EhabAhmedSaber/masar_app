import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/my_courses/domain/repositories/my_courses_repository.dart';

abstract class MyCoursesState {
  const MyCoursesState();
}

class MyCoursesInitial extends MyCoursesState {
  const MyCoursesInitial();
}

class MyCoursesLoading extends MyCoursesState {
  const MyCoursesLoading();
}

class MyCoursesLoaded extends MyCoursesState {
  final List<CourseModel> courses;
  final String activeTab; // 'active' or 'completed'

  const MyCoursesLoaded({
    required this.courses,
    required this.activeTab,
  });
}

class MyCoursesError extends MyCoursesState {
  final String message;
  const MyCoursesError(this.message);
}

class MyCoursesCubit extends Cubit<MyCoursesState> {
  final MyCoursesRepository repository;

  MyCoursesCubit({required this.repository}) : super(const MyCoursesInitial());

  Future<void> fetchMyCourses({String status = 'active'}) async {
    emit(const MyCoursesLoading());
    try {
      final courses = await repository.getMyCourses(status: status);
      emit(MyCoursesLoaded(courses: courses, activeTab: status));
    } catch (e) {
      emit(MyCoursesError(e.toString()));
    }
  }
}
