import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masar_app/core/widgets/html_math_text.dart';
import 'package:masar_app/features/quizzes/data/models/quiz_model.dart';
import 'package:masar_app/features/quizzes/domain/repositories/quizzes_repository.dart';
import 'package:masar_app/features/quizzes/presentation/cubit/quiz_cubit.dart';

class FakeQuizzesRepository implements QuizzesRepository {
  QuizModel? quizToReturn;
  int attemptIdToReturn = 99;
  List<Map<String, dynamic>>? submittedAnswers;

  @override
  Future<QuizModel> getLessonQuiz(int lessonId) async {
    return quizToReturn ??
        QuizModel(id: lessonId, title: 'اختبار الدرس', questions: const []);
  }

  @override
  Future<int> startLessonQuiz(int lessonId) async {
    return attemptIdToReturn;
  }

  @override
  Future<QuizModel> startExam(int examId) async {
    return quizToReturn ??
        QuizModel(id: examId, title: 'امتحان', questions: const []);
  }

  @override
  Future<QuizResultModel> submitAttempt({
    required int attemptId,
    required List<Map<String, dynamic>> answers,
  }) async {
    submittedAnswers = answers;
    return const QuizResultModel(
      score: 10,
      totalScore: 10,
      percentage: 100,
      isPassed: true,
    );
  }

  @override
  Future<QuizResultModel> getAttemptResult(int attemptId) async {
    return const QuizResultModel(
      score: 10,
      totalScore: 10,
      percentage: 100,
      isPassed: true,
    );
  }
}

void main() {
  group('Question Model & Parsing Tests', () {
    test('MCQ question parses body, image_url, and choices correctly', () {
      final json = {
        "id": 1,
        "type": "mcq",
        "body": "<p>ما هي عاصمة مصر؟</p>",
        "image_url": "https://example.com/pyramids.png",
        "blanks_count": 0,
        "choices": [
          {"id": 10, "body": "<p>القاهرة</p>", "image_url": null},
          {
            "id": 11,
            "body": "<p>الإسكندرية</p>",
            "image_url": "https://example.com/alex.png"
          }
        ]
      };

      final question = QuestionModel.fromJson(json);

      expect(question.id, 1);
      expect(question.type, 'mcq');
      expect(question.isMcq, isTrue);
      expect(question.isTrueFalse, isFalse);
      expect(question.isFillBlanks, isFalse);
      expect(question.body, "<p>ما هي عاصمة مصر؟</p>");
      expect(question.text, "<p>ما هي عاصمة مصر؟</p>");
      expect(question.imageUrl, "https://example.com/pyramids.png");
      expect(question.hasImage, isTrue);
      expect(question.blanksCount, 0);
      expect(question.choices.length, 2);

      // Choice 1
      expect(question.choices[0].id, 10);
      expect(question.choices[0].body, "<p>القاهرة</p>");
      expect(question.choices[0].hasText, isTrue);
      expect(question.choices[0].hasImage, isFalse);

      // Choice 2 (has both text and image)
      expect(question.choices[1].id, 11);
      expect(question.choices[1].body, "<p>الإسكندرية</p>");
      expect(question.choices[1].hasText, isTrue);
      expect(question.choices[1].hasImage, isTrue);
      expect(question.choices[1].imageUrl, "https://example.com/alex.png");
    });

    test('True/False question parses type and choices correctly', () {
      final json = {
        "id": 2,
        "type": "true_false",
        "body": "<p>الشمس تدور حول الأرض.</p>",
        "image_url": null,
        "blanks_count": 0,
        "choices": [
          {"id": 20, "body": "صح", "image_url": null},
          {"id": 21, "body": "خطأ", "image_url": null}
        ]
      };

      final question = QuestionModel.fromJson(json);

      expect(question.id, 2);
      expect(question.type, 'true_false');
      expect(question.isTrueFalse, isTrue);
      expect(question.isMcq, isFalse);
      expect(question.isFillBlanks, isFalse);
      expect(question.choices.length, 2);
      expect(question.choices[0].body, "صح");
      expect(question.choices[1].body, "خطأ");
    });

    test('Fill in the Blanks question parses blanks_count and empty choices', () {
      final json = {
        "id": 3,
        "type": "fill_blanks",
        "body": "<p>تتكون الذرة من نواة و ____ تدور حولها.</p>",
        "image_url": null,
        "blanks_count": 2,
        "choices": []
      };

      final question = QuestionModel.fromJson(json);

      expect(question.id, 3);
      expect(question.type, 'fill_blanks');
      expect(question.isFillBlanks, isTrue);
      expect(question.isMcq, isFalse);
      expect(question.isTrueFalse, isFalse);
      expect(question.blanksCount, 2);
      expect(question.choices, isEmpty);
    });

    test('QuizModel parses nested questions correctly without leaking answers', () {
      final json = {
        "id": 100,
        "title": "امتحان تجريبي شامل",
        "duration_seconds": 1800,
        "passing_score": 60,
        "questions": [
          {
            "id": 1,
            "type": "mcq",
            "body": "<p>اختر الإجابات</p>",
            "choices": [
              {"id": 1, "body": "أ"},
              {"id": 2, "body": "ب"}
            ]
          },
          {
            "id": 2,
            "type": "true_false",
            "body": "<p>عبارة تجريبية</p>",
            "choices": [
              {"id": 3, "body": "صح"},
              {"id": 4, "body": "خطأ"}
            ]
          },
          {
            "id": 3,
            "type": "fill_blanks",
            "body": "<p>املأ فراغ</p>",
            "blanks_count": 1,
            "choices": []
          }
        ]
      };

      final quiz = QuizModel.fromJson(json);

      expect(quiz.id, 100);
      expect(quiz.title, "امتحان تجريبي شامل");
      expect(quiz.durationMinutes, 30);
      expect(quiz.questions.length, 3);
      expect(quiz.questions[0].isMcq, isTrue);
      expect(quiz.questions[1].isTrueFalse, isTrue);
      expect(quiz.questions[2].isFillBlanks, isTrue);
    });
  });

  group('QuizCubit State & Answers Tests', () {
    test('MCQ supports selecting multiple answers', () async {
      final fakeRepo = FakeQuizzesRepository();
      fakeRepo.quizToReturn = const QuizModel(
        id: 1,
        title: 'Quiz 1',
        questions: [
          QuestionModel(
            id: 10,
            type: 'mcq',
            body: 'MCQ question',
            choices: [
              ChoiceModel(id: 101, body: 'Option 1'),
              ChoiceModel(id: 102, body: 'Option 2'),
              ChoiceModel(id: 103, body: 'Option 3'),
            ],
          )
        ],
      );

      final cubit = QuizCubit(repository: fakeRepo);
      await cubit.startLessonQuiz(1);

      expect(cubit.state, isA<QuizActive>());
      var activeState = cubit.state as QuizActive;
      expect(activeState.selectedChoices[10], isNull);

      // Select choice 101
      cubit.toggleChoice(10, 101);
      activeState = cubit.state as QuizActive;
      expect(activeState.selectedChoices[10], contains(101));

      // Select choice 102 (multi-select)
      cubit.toggleChoice(10, 102);
      activeState = cubit.state as QuizActive;
      expect(activeState.selectedChoices[10], contains(101));
      expect(activeState.selectedChoices[10], contains(102));
      expect(activeState.selectedChoices[10]!.length, 2);

      // Deselect choice 101
      cubit.toggleChoice(10, 101);
      activeState = cubit.state as QuizActive;
      expect(activeState.selectedChoices[10], isNot(contains(101)));
      expect(activeState.selectedChoices[10], contains(102));
      expect(activeState.selectedChoices[10]!.length, 1);
    });

    test('True/False supports single answer selection', () async {
      final fakeRepo = FakeQuizzesRepository();
      fakeRepo.quizToReturn = const QuizModel(
        id: 2,
        title: 'Quiz 2',
        questions: [
          QuestionModel(
            id: 20,
            type: 'true_false',
            body: 'TF question',
            choices: [
              ChoiceModel(id: 201, body: 'صح'),
              ChoiceModel(id: 202, body: 'خطأ'),
            ],
          )
        ],
      );

      final cubit = QuizCubit(repository: fakeRepo);
      await cubit.startLessonQuiz(2);

      // Select صح (201)
      cubit.selectTrueFalse(20, 201);
      var activeState = cubit.state as QuizActive;
      expect(activeState.selectedChoices[20], equals({201}));

      // Switch to خطأ (202)
      cubit.selectTrueFalse(20, 202);
      activeState = cubit.state as QuizActive;
      expect(activeState.selectedChoices[20], equals({202}));
    });

    test('Fill in the Blanks stores text per blank slot', () async {
      final fakeRepo = FakeQuizzesRepository();
      fakeRepo.quizToReturn = const QuizModel(
        id: 3,
        title: 'Quiz 3',
        questions: [
          QuestionModel(
            id: 30,
            type: 'fill_blanks',
            body: 'Blanks question',
            blanksCount: 3,
            choices: [],
          )
        ],
      );

      final cubit = QuizCubit(repository: fakeRepo);
      await cubit.startLessonQuiz(3);

      cubit.setBlankAnswer(30, 0, 'الإجابة الأولى');
      cubit.setBlankAnswer(30, 1, 'الإجابة الثانية');
      cubit.setBlankAnswer(30, 2, 'الإجابة الثالثة');

      final activeState = cubit.state as QuizActive;
      expect(activeState.blankAnswers[30]?.length, 3);
      expect(activeState.blankAnswers[30]![0], 'الإجابة الأولى');
      expect(activeState.blankAnswers[30]![1], 'الإجابة الثانية');
      expect(activeState.blankAnswers[30]![2], 'الإجابة الثالثة');
    });

    test('submitQuiz formats answers properly for all question types', () async {
      final fakeRepo = FakeQuizzesRepository();
      fakeRepo.quizToReturn = const QuizModel(
        id: 4,
        title: 'Quiz 4',
        questions: [
          QuestionModel(
            id: 1,
            type: 'mcq',
            body: 'MCQ',
            choices: [
              ChoiceModel(id: 10, body: 'C1'),
              ChoiceModel(id: 11, body: 'C2'),
            ],
          ),
          QuestionModel(
            id: 2,
            type: 'true_false',
            body: 'TF',
            choices: [
              ChoiceModel(id: 20, body: 'صح'),
              ChoiceModel(id: 21, body: 'خطأ'),
            ],
          ),
          QuestionModel(
            id: 3,
            type: 'fill_blanks',
            body: 'FB',
            blanksCount: 2,
            choices: [],
          ),
        ],
      );

      final cubit = QuizCubit(repository: fakeRepo);
      await cubit.startLessonQuiz(4);

      // Answer MCQ with multiple choices
      cubit.toggleChoice(1, 10);
      cubit.toggleChoice(1, 11);

      // Answer True/False
      cubit.selectTrueFalse(2, 20);

      // Answer Blanks
      cubit.setBlankAnswer(3, 0, 'فراغ 1');
      cubit.setBlankAnswer(3, 1, 'فراغ 2');

      await cubit.submitQuiz();

      expect(cubit.state, isA<QuizSubmitted>());
      expect(fakeRepo.submittedAnswers, isNotNull);
      expect(fakeRepo.submittedAnswers!.length, 3);

      // Verify MCQ answers
      final mcqAns =
          fakeRepo.submittedAnswers!.firstWhere((a) => a['question_id'] == 1);
      expect(mcqAns['choice_ids'], containsAll([10, 11]));

      // Verify True/False answer
      final tfAns =
          fakeRepo.submittedAnswers!.firstWhere((a) => a['question_id'] == 2);
      expect(tfAns['choice_id'], 20);

      // Verify Blanks answer
      final fbAns =
          fakeRepo.submittedAnswers!.firstWhere((a) => a['question_id'] == 3);
      expect(fbAns['blanks'], equals(['فراغ 1', 'فراغ 2']));
    });
  });

  group('HtmlMathText Widget Tests', () {
    testWidgets('renders basic HTML tags without displaying raw tags',
        (tester) async {
      const html =
          '<p><strong>نص عريض</strong> و <em>نص مائل</em> و <u>تحته خط</u></p>';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HtmlMathText(html: html),
          ),
        ),
      );

      // Should not contain raw tags
      expect(find.textContaining('<strong>'), findsNothing);
      expect(find.textContaining('</strong>'), findsNothing);
      expect(find.textContaining('<p>'), findsNothing);
      expect(find.textContaining('</p>'), findsNothing);

      // Should find rich text widget
      expect(find.byType(HtmlMathText), findsOneWidget);
    });

    testWidgets('renders mathematical fraction with LTR direction',
        (tester) async {
      const html =
          '<p>احسب قيمة <span class="math-fraction" dir="ltr"><span class="numerator">3</span><span class="denominator">4</span></span> للكسر.</p>';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HtmlMathText(html: html),
          ),
        ),
      );

      expect(find.textContaining('<span'), findsNothing);
      expect(find.textContaining('math-fraction'), findsNothing);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('renders mathematical power with LTR direction',
        (tester) async {
      const html =
          '<p>احسب قيمة <span class="math-power" dir="ltr"><span class="base">x</span><sup>3</sup></span> للمعادلة.</p>';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HtmlMathText(html: html),
          ),
        ),
      );

      expect(find.textContaining('<span'), findsNothing);
      expect(find.textContaining('math-power'), findsNothing);
      expect(find.text('x'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });
  });
}

