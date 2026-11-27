import 'package:flutter_test/flutter_test.dart';
import 'package:masar_app/features/quizzes/data/models/quiz_model.dart';

void main() {
  group('Quiz API parsing tests', () {
    test('QuizModel parses GET /api/v1/lessons/{id}/quiz response correctly', () {
      final json = {
        "id": 3,
        "title": "اختبار: الاقترانات وأنواعها",
        "duration_seconds": 600,
        "passing_score": 50,
        "questions_count": 1,
        "questions": [
          {
            "id": 3,
            "body": "أي علاقة تمثل اقتراناً؟",
            "choices": [
              {"id": 5, "body": "كل عنصر له أكثر من صورة"},
              {"id": 6, "body": "كل عنصر له صورة واحدة"}
            ]
          }
        ]
      };

      final quiz = QuizModel.fromJson(json);

      expect(quiz.id, 3);
      expect(quiz.title, "اختبار: الاقترانات وأنواعها");
      expect(quiz.durationMinutes, 10);
      expect(quiz.passingScore, 50);
      expect(quiz.questions.length, 1);
      expect(quiz.questions.first.id, 3);
      expect(quiz.questions.first.text, "أي علاقة تمثل اقتراناً؟");
      expect(quiz.questions.first.choices.length, 2);
      expect(quiz.questions.first.choices[0].id, 5);
      expect(quiz.questions.first.choices[0].text, "كل عنصر له أكثر من صورة");
      expect(quiz.questions.first.choices[1].id, 6);
      expect(quiz.questions.first.choices[1].text, "كل عنصر له صورة واحدة");
    });

    test('QuizResultModel parses POST /api/v1/quiz-attempts/{id}/submit response correctly', () {
      final json = {
        "message": "مبروك! اجتزت الاختبار.",
        "result": {
          "id": 4,
          "quiz_id": 3,
          "title": "اختبار: الاقترانات وأنواعها",
          "score_percent": 100,
          "correct_count": 1,
          "wrong_count": 0,
          "passed": true,
          "started_at": "2026-10-28T13:35:48+03:00",
          "submitted_at": "2026-10-28T13:36:03+03:00",
          "duration_seconds": 15,
          "course": {
            "id": 1,
            "title": "التأسيس الشامل في الرياضيات"
          },
          "next_lesson": {
            "id": 4,
            "title": "الدوال التربيعية",
            "position": 4
          }
        },
        "review": [
          {
            "question_id": 3,
            "question": "أي علاقة تمثل اقتراناً؟",
            "choice_id": 6,
            "is_correct": true,
            "correct_choice_id": 6
          }
        ]
      };

      final result = QuizResultModel.fromJson(json);

      expect(result.isPassed, true);
      expect(result.score, 1.0);
      expect(result.percentage, 100.0);
      expect(result.correctCount, 1);
      expect(result.wrongCount, 0);
      expect(result.message, "مبروك! اجتزت الاختبار.");
      expect(result.nextLesson, isNotNull);
      expect(result.nextLesson!.id, 4);
      expect(result.nextLesson!.title, "الدوال التربيعية");
      expect(result.reviews.length, 1);
      expect(result.reviews.first.isCorrect, true);
      expect(result.reviews.first.choiceId, 6);
    });
  });
}
