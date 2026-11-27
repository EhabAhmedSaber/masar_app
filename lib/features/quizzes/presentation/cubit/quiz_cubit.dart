import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection_container.dart';
import '../../../home/presentation/cubit/home_cubit.dart';
import '../../../margin/domain/repositories/margin_repository.dart';
import '../../data/models/quiz_model.dart';
import '../../domain/repositories/quizzes_repository.dart';

abstract class QuizState {
  const QuizState();
}

class QuizInitial extends QuizState {
  const QuizInitial();
}

class QuizLoading extends QuizState {
  const QuizLoading();
}

class QuizActive extends QuizState {
  final QuizModel quiz;
  final int attemptId;
  final int currentQuestionIndex;

  /// questionId -> Set of selected choiceIds (for MCQ and True/False)
  final Map<int, Set<int>> selectedChoices;

  /// questionId -> List of answers for each blank (for fill_blanks)
  final Map<int, List<String>> blankAnswers;

  /// Backward-compatibility map: questionId -> first choiceId
  final Map<int, int> selectedAnswers;

  const QuizActive({
    required this.quiz,
    required this.attemptId,
    this.currentQuestionIndex = 0,
    this.selectedChoices = const {},
    this.blankAnswers = const {},
    this.selectedAnswers = const {},
  });

  QuizActive copyWith({
    int? currentQuestionIndex,
    Map<int, Set<int>>? selectedChoices,
    Map<int, List<String>>? blankAnswers,
    Map<int, int>? selectedAnswers,
  }) {
    return QuizActive(
      quiz: quiz,
      attemptId: attemptId,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      selectedChoices: selectedChoices ?? this.selectedChoices,
      blankAnswers: blankAnswers ?? this.blankAnswers,
      selectedAnswers: selectedAnswers ?? this.selectedAnswers,
    );
  }
}

class QuizSubmitting extends QuizState {
  const QuizSubmitting();
}

class QuizSubmitted extends QuizState {
  final QuizResultModel result;
  const QuizSubmitted(this.result);
}

class QuizError extends QuizState {
  final String message;
  const QuizError(this.message);
}

class QuizCubit extends Cubit<QuizState> {
  final QuizzesRepository repository;
  final MarginRepository? marginRepository;

  QuizCubit({
    required this.repository,
    this.marginRepository,
  }) : super(const QuizInitial());

  Future<void> startLessonQuiz(int lessonId) async {
    emit(const QuizLoading());
    try {
      final quiz = await repository.getLessonQuiz(lessonId);
      final attemptId = await repository.startLessonQuiz(lessonId);
      emit(QuizActive(
        quiz: quiz,
        attemptId: attemptId,
        currentQuestionIndex: 0,
        selectedChoices: {},
        blankAnswers: {},
        selectedAnswers: {},
      ));
    } catch (e) {
      // Fallback: try starting as an exam if lesson quiz route returned error
      try {
        final examQuiz = await repository.startExam(lessonId);
        emit(QuizActive(
          quiz: examQuiz,
          attemptId: lessonId,
          currentQuestionIndex: 0,
          selectedChoices: {},
          blankAnswers: {},
          selectedAnswers: {},
        ));
      } catch (_) {
        emit(QuizError(e.toString()));
      }
    }
  }

  Future<void> startExam(int examId) async {
    emit(const QuizLoading());
    try {
      final quiz = await repository.startExam(examId);
      emit(QuizActive(
        quiz: quiz,
        attemptId: examId,
        currentQuestionIndex: 0,
        selectedChoices: {},
        blankAnswers: {},
        selectedAnswers: {},
      ));
    } catch (e) {
      // Fallback: try starting as lesson quiz if needed
      try {
        final quiz = await repository.getLessonQuiz(examId);
        final attemptId = await repository.startLessonQuiz(examId);
        emit(QuizActive(
          quiz: quiz,
          attemptId: attemptId,
          currentQuestionIndex: 0,
          selectedChoices: {},
          blankAnswers: {},
          selectedAnswers: {},
        ));
      } catch (_) {
        emit(QuizError(e.toString()));
      }
    }
  }

  /// Toggle choice selection for MCQ questions (supports multiple selections)
  void toggleChoice(int questionId, int choiceId) {
    if (state is QuizActive) {
      final current = state as QuizActive;
      final updatedChoices =
          Map<int, Set<int>>.from(current.selectedChoices);
      final currentSet = Set<int>.from(updatedChoices[questionId] ?? <int>{});

      if (currentSet.contains(choiceId)) {
        currentSet.remove(choiceId);
      } else {
        currentSet.add(choiceId);
      }
      updatedChoices[questionId] = currentSet;

      final updatedAnswers = Map<int, int>.from(current.selectedAnswers);
      if (currentSet.isNotEmpty) {
        updatedAnswers[questionId] = currentSet.first;
      } else {
        updatedAnswers.remove(questionId);
      }

      emit(current.copyWith(
        selectedChoices: updatedChoices,
        selectedAnswers: updatedAnswers,
      ));
    }
  }

  /// Select choice for True/False questions (single selection)
  void selectTrueFalse(int questionId, int choiceId) {
    if (state is QuizActive) {
      final current = state as QuizActive;
      final updatedChoices =
          Map<int, Set<int>>.from(current.selectedChoices);
      updatedChoices[questionId] = {choiceId};

      final updatedAnswers = Map<int, int>.from(current.selectedAnswers);
      updatedAnswers[questionId] = choiceId;

      emit(current.copyWith(
        selectedChoices: updatedChoices,
        selectedAnswers: updatedAnswers,
      ));
    }
  }

  /// Backward-compatible selectChoice method
  void selectChoice(int questionId, int choiceId) {
    if (state is QuizActive) {
      final current = state as QuizActive;
      final question = current.quiz.questions.firstWhere(
        (q) => q.id == questionId,
        orElse: () => QuestionModel(id: questionId, body: ''),
      );

      if (question.isMcq) {
        toggleChoice(questionId, choiceId);
      } else {
        selectTrueFalse(questionId, choiceId);
      }
    }
  }

  /// Set answer for a specific blank index in fill_blanks questions
  void setBlankAnswer(int questionId, int blankIndex, String value) {
    if (state is QuizActive) {
      final current = state as QuizActive;
      final updatedBlanks =
          Map<int, List<String>>.from(current.blankAnswers);

      final question = current.quiz.questions.firstWhere(
        (q) => q.id == questionId,
        orElse: () => QuestionModel(id: questionId, body: ''),
      );

      final count = question.blanksCount > 0 ? question.blanksCount : 1;
      final currentList = List<String>.from(
        updatedBlanks[questionId] ?? List.filled(count, ''),
      );

      if (currentList.length < count) {
        currentList.addAll(List.filled(count - currentList.length, ''));
      }

      if (blankIndex >= 0 && blankIndex < currentList.length) {
        currentList[blankIndex] = value;
      }
      updatedBlanks[questionId] = currentList;

      emit(current.copyWith(blankAnswers: updatedBlanks));
    }
  }

  void goToQuestion(int index) {
    if (state is QuizActive) {
      final current = state as QuizActive;
      if (index >= 0 && index < current.quiz.questions.length) {
        emit(current.copyWith(currentQuestionIndex: index));
      }
    }
  }

  Future<void> submitQuiz() async {
    if (state is QuizActive) {
      final current = state as QuizActive;
      emit(const QuizSubmitting());
      try {
        final List<Map<String, dynamic>> answersList = [];

        for (final question in current.quiz.questions) {
          if (question.isFillBlanks) {
            final blanks = current.blankAnswers[question.id] ?? [];
            answersList.add({
              'question_id': question.id,
              'blanks': blanks,
            });
          } else {
            final choices = current.selectedChoices[question.id];
            if (choices != null && choices.isNotEmpty) {
              if (choices.length == 1) {
                answersList.add({
                  'question_id': question.id,
                  'choice_id': choices.first,
                });
              } else {
                answersList.add({
                  'question_id': question.id,
                  'choice_id': choices.first,
                  'choice_ids': choices.toList(),
                });
              }
            } else if (current.selectedAnswers.containsKey(question.id)) {
              answersList.add({
                'question_id': question.id,
                'choice_id': current.selectedAnswers[question.id],
              });
            }
          }
        }

        final result = await repository.submitAttempt(
          attemptId: current.attemptId,
          answers: answersList,
        );

        // Immediately request fresh margin from GET /api/v1/margin
        try {
          final marginRepo = marginRepository ??
              (sl.isRegistered<MarginRepository>()
                  ? sl<MarginRepository>()
                  : null);
          if (marginRepo != null) {
            final freshMargin = await marginRepo.getMargin();
            if (sl.isRegistered<HomeCubit>()) {
              sl<HomeCubit>().updateTodayMargin(freshMargin);
            }
          }
        } catch (_) {}

        emit(QuizSubmitted(result));
      } catch (e) {
        emit(QuizError(e.toString()));
      }
    }
  }
}
