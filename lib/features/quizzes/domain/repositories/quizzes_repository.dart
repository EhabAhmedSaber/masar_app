import '../../data/models/quiz_model.dart';

abstract class QuizzesRepository {
  Future<QuizModel> getLessonQuiz(int lessonId);
  Future<int> startLessonQuiz(int lessonId);
  Future<QuizModel> startExam(int examId);
  Future<QuizResultModel> submitAttempt({
    required int attemptId,
    required List<Map<String, dynamic>> answers,
  });
  Future<QuizResultModel> getAttemptResult(int attemptId);
}
