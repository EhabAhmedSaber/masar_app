import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/course_model.dart';
import '../../domain/repositories/courses_repository.dart';

// Catalog State
abstract class CoursesState {
  const CoursesState();
}

class CoursesInitial extends CoursesState {
  const CoursesInitial();
}

class CoursesLoading extends CoursesState {
  const CoursesLoading();
}

class CoursesLoaded extends CoursesState {
  final List<CourseModel> courses;
  final String? activeQuery;
  final int? activeCategory;
  final bool isFreeOnly;
  final int? activeGradeLevel;

  const CoursesLoaded({
    required this.courses,
    this.activeQuery,
    this.activeCategory,
    this.isFreeOnly = false,
    this.activeGradeLevel,
  });
}

class CoursesError extends CoursesState {
  final String message;
  const CoursesError(this.message);
}

class CoursesCubit extends Cubit<CoursesState> {
  final CoursesRepository repository;

  CoursesCubit({required this.repository}) : super(const CoursesInitial());

  Future<void> fetchCourses({
    String? query,
    int? categoryId,
    int? gradeLevelId,
    bool isFreeOnly = false,
  }) async {
    emit(const CoursesLoading());
    try {
      final courses = await repository.getCourses(
        query: query,
        categoryId: categoryId,
        gradeLevelId: gradeLevelId,
      );
      final filteredCourses = isFreeOnly
          ? courses.where((c) => c.price <= 0).toList()
          : courses;

      emit(CoursesLoaded(
        courses: filteredCourses,
        activeQuery: query,
        activeCategory: categoryId,
        isFreeOnly: isFreeOnly,
        activeGradeLevel: gradeLevelId,
      ));
    } catch (e) {
      emit(CoursesError(e.toString()));
    }
  }
}

// Course Details State
abstract class CourseDetailsState {
  const CourseDetailsState();
}

class CourseDetailsInitial extends CourseDetailsState {
  const CourseDetailsInitial();
}

class CourseDetailsLoading extends CourseDetailsState {
  const CourseDetailsLoading();
}

class CourseDetailsLoaded extends CourseDetailsState {
  final CourseModel course;
  const CourseDetailsLoaded(this.course);
}

class CourseDetailsPurchasing extends CourseDetailsState {
  final CourseModel course;
  const CourseDetailsPurchasing(this.course);
}

class CourseDetailsPurchased extends CourseDetailsState {
  final CourseModel course;
  const CourseDetailsPurchased(this.course);
}

class CourseDetailsError extends CourseDetailsState {
  final String message;
  const CourseDetailsError(this.message);
}

class CourseDetailsCubit extends Cubit<CourseDetailsState> {
  final CoursesRepository repository;

  CourseDetailsCubit({required this.repository})
      : super(const CourseDetailsInitial());

  Future<void> loadDetails(int courseId) async {
    emit(const CourseDetailsLoading());
    try {
      var course = await repository.getCourseDetails(courseId);
      if (course.sections.isEmpty) {
        try {
          final curriculum = await repository.getCourseCurriculum(courseId);
          if (curriculum.sections.isNotEmpty) {
            course = course.copyWith(
              sections: curriculum.sections,
              lessons: (course.lessons == null || course.lessons!.isEmpty)
                  ? curriculum.lessons
                  : course.lessons,
              rootExams: course.rootExams.isEmpty
                  ? curriculum.rootExams
                  : course.rootExams,
            );
          }
        } catch (_) {}
      }
      emit(CourseDetailsLoaded(course));
    } catch (e) {
      emit(CourseDetailsError(e.toString()));
    }
  }

  Future<void> purchaseCourse(CourseModel currentCourse) async {
    if (currentCourse.price <= 0) {
      emit(CourseDetailsPurchased(currentCourse));
      return;
    }
    emit(CourseDetailsPurchasing(currentCourse));
    try {
      await repository.purchaseCourse(currentCourse.id);
      // Reload details to get unlocked lessons
      final refreshed = await repository.getCourseDetails(currentCourse.id);
      emit(CourseDetailsPurchased(refreshed));
    } catch (e) {
      emit(CourseDetailsError(e.toString()));
      emit(CourseDetailsLoaded(currentCourse));
    }
  }
}
