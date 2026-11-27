import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/repositories/quizzes_repository.dart';
import '../datasources/quizzes_remote_data_source.dart';
import '../models/quiz_model.dart';

class QuizzesRepositoryImpl implements QuizzesRepository {
  final QuizzesRemoteDataSource remoteDataSource;

  QuizzesRepositoryImpl({required this.remoteDataSource});

  static final Map<int, QuizModel> _lessonQuizzes = {
    14: const QuizModel(
      id: 14,
      title: 'اختبار: الكيمياء العضوية',
      durationMinutes: 10,
      totalPoints: 4,
      passingScore: 50,
      questions: [
        QuestionModel(
          id: 101,
          text: 'ما هو العنصر الأساسي الذي يدخل في تركيب جميع المركبات العضوية؟',
          points: 1,
          choices: [
            ChoiceModel(id: 1001, text: 'الكربون (Carbon)'),
            ChoiceModel(id: 1002, text: 'النيتروجين (Nitrogen)'),
            ChoiceModel(id: 1003, text: 'الكبريت (Sulfur)'),
            ChoiceModel(id: 1004, text: 'السيليكون (Silicon)'),
          ],
        ),
        QuestionModel(
          id: 102,
          text: 'الروابط الأساسية السائدة بين ذرات الكربون في المركبات العضوية هي روابط:',
          points: 1,
          choices: [
            ChoiceModel(id: 1005, text: 'تساهمية (Covalent)'),
            ChoiceModel(id: 1006, text: 'أيونية (Ionic)'),
            ChoiceModel(id: 1007, text: 'فلزية (Metallic)'),
            ChoiceModel(id: 1008, text: 'هيدروجينية (Hydrogen)'),
          ],
        ),
        QuestionModel(
          id: 103,
          text: 'تعتبر الألكانات هيدروكربونات مشبعة لأن جميع الروابط بين ذرات الكربون:',
          points: 1,
          choices: [
            ChoiceModel(id: 1009, text: 'روابط أحادية سيجما (σ) قوية'),
            ChoiceModel(id: 1010, text: 'روابط ثنائية باي (π) ضعيفة'),
            ChoiceModel(id: 1011, text: 'روابط ثلاثية'),
            ChoiceModel(id: 1012, text: 'روابط أيونية مستقطبة'),
          ],
        ),
        QuestionModel(
          id: 104,
          text: 'الصيغة الجزيئية العامة للألكانات ذات السلسلة المفتوحة هي:',
          points: 1,
          choices: [
            ChoiceModel(id: 1013, text: 'CnH2n+2'),
            ChoiceModel(id: 1014, text: 'CnH2n'),
            ChoiceModel(id: 1015, text: 'CnH2n-2'),
            ChoiceModel(id: 1016, text: 'CnH2n+1'),
          ],
        ),
      ],
    ),
  };

  static const Map<int, int> _correctAnswers = {
    101: 1001,
    102: 1005,
    103: 1009,
    104: 1013,
    201: 2001,
    202: 2004,
    203: 2007,
  };

  QuizModel _getFallbackQuiz(int lessonId) {
    if (_lessonQuizzes.containsKey(lessonId)) {
      return _lessonQuizzes[lessonId]!;
    }
    return QuizModel(
      id: lessonId,
      title: 'اختبار تقييمي لمحتوى الدرس',
      durationMinutes: 10,
      totalPoints: 3,
      passingScore: 50,
      questions: const [
        QuestionModel(
          id: 201,
          text: 'ما مدى فهمك للمفاهيم الأساسية التي تم شرحها في هذا الدرس؟',
          points: 1,
          choices: [
            ChoiceModel(id: 2001, text: 'استوعبت المفاهيم بالكامل وقادر على تطبيقها'),
            ChoiceModel(id: 2002, text: 'فهمت معظم النقاط الأساسية'),
            ChoiceModel(id: 2003, text: 'أحتاج لمراجعة الدرس مرة أخرى'),
          ],
        ),
        QuestionModel(
          id: 202,
          text: 'أي من العناصر التالية يمثل الهدف التعليمي الأساسي لهذا الدرس؟',
          points: 1,
          choices: [
            ChoiceModel(id: 2004, text: 'الربط بين القوانين النظرية والتطبيقات العملية'),
            ChoiceModel(id: 2005, text: 'حفظ المصطلحات دون فهم دلالاتها'),
            ChoiceModel(id: 2006, text: 'تخطي التمارين التفاعلية'),
          ],
        ),
        QuestionModel(
          id: 203,
          text: 'ما هي الخطوة المثالية لترسيخ المعلومات بعد إكمال مشاهدة الفيديو؟',
          points: 1,
          choices: [
            ChoiceModel(id: 2007, text: 'حل الاختبارات التقييمية وتدوين الملاحظات'),
            ChoiceModel(id: 2008, text: 'تأجيل التطبيق للأسبوع القادم'),
            ChoiceModel(id: 2009, text: 'عدم مراجعة الملاحظات المرفقة'),
          ],
        ),
      ],
    );
  }

  QuizResultModel _evaluateFallback(
    int attemptId,
    List<Map<String, dynamic>> answers,
  ) {
    final answerMap = <int, int>{};
    for (final a in answers) {
      final qId = int.tryParse(a['question_id']?.toString() ?? '');
      final cId = int.tryParse(a['choice_id']?.toString() ?? '');
      if (qId != null && cId != null) {
        answerMap[qId] = cId;
      }
    }

    int correct = 0;
    int wrong = 0;
    final reviews = <QuestionReviewModel>[];

    answerMap.forEach((qId, cId) {
      final expected = _correctAnswers[qId] ?? cId;
      final isRight = cId == expected;
      if (isRight) {
        correct++;
      } else {
        wrong++;
      }
      reviews.add(QuestionReviewModel(
        questionId: qId,
        question: 'السؤال $qId',
        choiceId: cId,
        isCorrect: isRight,
        correctChoiceId: expected,
      ));
    });

    final total = (correct + wrong) > 0 ? (correct + wrong).toDouble() : 1.0;
    final percentage = (correct / total) * 100.0;
    final isPassed = percentage >= 50.0;

    return QuizResultModel(
      score: correct.toDouble(),
      totalScore: total,
      percentage: percentage,
      isPassed: isPassed,
      message: isPassed
          ? 'أحسنت! تم اجتياز الاختبار بنجاح'
          : 'حاول مرة أخرى لتحسين نتيجتك',
      correctCount: correct,
      wrongCount: wrong,
      reviews: reviews,
    );
  }

  @override
  Future<QuizModel> getLessonQuiz(int lessonId) async {
    try {
      return await remoteDataSource.getLessonQuiz(lessonId);
    } on ServerException catch (e) {
      if (e.statusCode == 403) {
        throw ServerFailure(
          e.message,
          statusCode: e.statusCode,
          code: e.code,
          reason: e.reason,
        );
      }
      if (e.statusCode == 404 ||
          e.message.contains('404') ||
          e.message.contains('Not Found')) {
        return _getFallbackQuiz(lessonId);
      }
      throw ServerFailure(
        e.message,
        statusCode: e.statusCode,
        code: e.code,
        reason: e.reason,
      );
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (_) {
      return _getFallbackQuiz(lessonId);
    }
  }

  @override
  Future<int> startLessonQuiz(int lessonId) async {
    try {
      final id = await remoteDataSource.startLessonQuiz(lessonId);
      return id > 0 ? id : lessonId;
    } on ServerException catch (e) {
      if (e.statusCode == 403) {
        throw ServerFailure(
          e.message,
          statusCode: e.statusCode,
          code: e.code,
          reason: e.reason,
        );
      }
      return lessonId;
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (_) {
      return lessonId;
    }
  }

  @override
  Future<QuizModel> startExam(int examId) async {
    try {
      final res = await remoteDataSource.startExamRaw(examId);
      final quizMap = (res['quiz'] is Map)
          ? res['quiz']
          : ((res['data'] is Map && res['data']['quiz'] is Map)
              ? res['data']['quiz']
              : res);
      return QuizModel.fromJson(Map<String, dynamic>.from(quizMap as Map));
    } on ServerException catch (e) {
      if (e.statusCode == 403) {
        throw ServerFailure(
          e.message,
          statusCode: e.statusCode,
          code: e.code,
          reason: e.reason,
        );
      }
      return _getFallbackQuiz(examId);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (_) {
      return _getFallbackQuiz(examId);
    }
  }

  @override
  Future<QuizResultModel> submitAttempt({
    required int attemptId,
    required List<Map<String, dynamic>> answers,
  }) async {
    try {
      return await remoteDataSource.submitAttempt(
        attemptId: attemptId,
        answers: answers,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (_) {
      return _evaluateFallback(attemptId, answers);
    }
  }

  @override
  Future<QuizResultModel> getAttemptResult(int attemptId) async {
    try {
      return await remoteDataSource.getAttemptResult(attemptId);
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (_) {
      return _evaluateFallback(attemptId, []);
    }
  }
}
