import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import '../../domain/repositories/lessons_repository.dart';

abstract class LessonState {
  const LessonState();
}

class LessonInitial extends LessonState {
  const LessonInitial();
}

class LessonLoading extends LessonState {
  const LessonLoading();
}

class LessonLoaded extends LessonState {
  final LessonModel lesson;
  final bool isNoteSaving;
  final String? noteSavedMessage;

  const LessonLoaded({
    required this.lesson,
    this.isNoteSaving = false,
    this.noteSavedMessage,
  });

  LessonLoaded copyWith({
    LessonModel? lesson,
    bool? isNoteSaving,
    String? noteSavedMessage,
  }) {
    return LessonLoaded(
      lesson: lesson ?? this.lesson,
      isNoteSaving: isNoteSaving ?? this.isNoteSaving,
      noteSavedMessage: noteSavedMessage,
    );
  }
}

class LessonError extends LessonState {
  final String message;
  const LessonError(this.message);
}

class LessonCubit extends Cubit<LessonState> {
  final LessonsRepository repository;

  LessonCubit({required this.repository}) : super(const LessonInitial());

  Future<void> loadLesson(int lessonId) async {
    emit(const LessonLoading());
    try {
      final lesson = await repository.getLessonDetails(lessonId);

      // Only register video opened for unlocked video lessons with a valid video URL
      if (lesson.isVideoKind &&
          !lesson.isLocked &&
          lesson.videoUrl != null &&
          lesson.videoUrl!.trim().isNotEmpty) {
        try {
          await repository.openLesson(lessonId);
        } catch (_) {}
      }

      emit(LessonLoaded(lesson: lesson));
    } catch (e) {
      emit(LessonError(e.toString()));
    }
  }

  Future<void> updateWatchProgress(int lessonId, int watchPercent) async {
    // Never send watch progress for quiz items
    if (state is LessonLoaded && (state as LessonLoaded).lesson.isQuizKind) {
      return;
    }
    try {
      await repository.saveProgress(lessonId, watchPercent);
    } catch (_) {}
  }

  Future<void> saveStudentNote(int lessonId, String noteBody) async {
    if (state is LessonLoaded) {
      final current = state as LessonLoaded;
      emit(current.copyWith(isNoteSaving: true));
      try {
        await repository.saveNote(lessonId, noteBody);
        emit(current.copyWith(
          isNoteSaving: false,
          noteSavedMessage: 'تم حفظ الملاحظة بنجاح',
        ));
      } catch (e) {
        emit(current.copyWith(
          isNoteSaving: false,
          noteSavedMessage: 'فشل حفظ الملاحظة: $e',
        ));
      }
    }
  }
}
