import 'package:flutter_test/flutter_test.dart';
import 'package:masar_app/core/utils/lock_reason_helper.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/quizzes/data/models/quiz_model.dart';

void main() {
  group('Lesson Kind & Lock Behavior Tests', () {
    test('Empty kind is treated as video, parses section_id correctly', () {
      final json = {
        "id": 101,
        "title": "مقدمة عامة",
        "section_id": 5,
        "kind": "",
        "video_url": "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
        "description": "وصف الدرس التجريبي",
        "attachments": ["file1.pdf"],
        "access": {
          "content_locked": false,
          "video_locked": false,
        }
      };

      final lesson = LessonModel.fromJson(json);

      expect(lesson.kind, 'video');
      expect(lesson.isVideoKind, isTrue);
      expect(lesson.isQuizKind, isFalse);
      expect(lesson.sectionId, 5);
      expect(lesson.videoUrl, isNotNull);
      expect(lesson.description, "وصف الدرس التجريبي");
      expect(lesson.attachments.length, 1);
      expect(lesson.isLocked, isFalse);
    });

    test('Quiz lesson kind has null videoUrl and empty attachments', () {
      final json = {
        "id": 102,
        "title": "امتحان الفصل الأول",
        "section_id": 5,
        "kind": "quiz",
        "video": {
          "url": "https://example.com/video.mp4"
        },
        "description": "تعليمات الامتحان",
        "attachments": ["exam_paper.pdf"],
        "access": {
          "content_locked": false,
          "video_locked": false,
        }
      };

      final lesson = LessonModel.fromJson(json);

      expect(lesson.kind, 'quiz');
      expect(lesson.isQuizKind, isTrue);
      expect(lesson.isVideoKind, isFalse);
      expect(lesson.videoUrl, isNull);
      expect(lesson.attachments, isEmpty);
      expect(lesson.description, "تعليمات الامتحان");
    });

    test('Locked content masks description to null and attachments to empty', () {
      final json = {
        "id": 103,
        "title": "درس مقفل",
        "section_id": 5,
        "kind": "video",
        "description": "سر لا يجب أن يظهر",
        "attachments": ["private.pdf"],
        "access": {
          "content_locked": true,
          "video_locked": true,
          "video_message": "المحتوى لسه ما بدأش",
          "video_reason": "not_started"
        }
      };

      final lesson = LessonModel.fromJson(json);

      expect(lesson.isLocked, isTrue);
      expect(lesson.contentLocked, isTrue);
      expect(lesson.description, isNull);
      expect(lesson.attachments, isEmpty);
      expect(lesson.videoMessage, "المحتوى لسه ما بدأش");
      expect(lesson.lockReason, "not_started");
    });

    test('Content not yet started according to starts_at is locked with not_started', () {
      final futureDate = DateTime.now().add(const Duration(days: 3)).toIso8601String();
      final json = {
        "id": 104,
        "title": "درس مستقبلي",
        "section_id": 6,
        "kind": "video",
        "starts_at": futureDate,
        "description": "وصف",
        "access": {
          "content_locked": false,
          "video_locked": false,
        }
      };

      final lesson = LessonModel.fromJson(json);

      expect(lesson.isLocked, isTrue);
      expect(lesson.lockReason, LockReasonHelper.notStarted);
      expect(lesson.videoMessage, "المحتوى لسه ما بدأش");
      expect(lesson.description, isNull);
    });

    test('Content past ends_at is locked with ended', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 3)).toIso8601String();
      final json = {
        "id": 105,
        "title": "امتحان منتهي",
        "section_id": 6,
        "kind": "quiz",
        "ends_at": pastDate,
        "description": "وصف",
        "access": {
          "content_locked": false,
          "video_locked": false,
        }
      };

      final lesson = LessonModel.fromJson(json);

      expect(lesson.isLocked, isTrue);
      expect(lesson.lockReason, LockReasonHelper.ended);
      expect(lesson.videoMessage, "وقت المحتوى خلّص");
      expect(lesson.description, isNull);
    });

    test('QuizNextLessonModel parses kind and section_id correctly', () {
      final json = {
        "id": 106,
        "title": "امتحان الدرس الثاني",
        "position": 3,
        "kind": "quiz",
        "section_id": 12
      };

      final nextLesson = QuizNextLessonModel.fromJson(json);

      expect(nextLesson.id, 106);
      expect(nextLesson.title, "امتحان الدرس الثاني");
      expect(nextLesson.position, 3);
      expect(nextLesson.kind, "quiz");
      expect(nextLesson.isQuiz, isTrue);
      expect(nextLesson.sectionId, 12);
    });

    test('CourseModel parses must_pass_quiz and sorts sections & items by order', () {
      final json = {
        "id": 1,
        "title": "كورس العلوم",
        "must_pass_quiz": true,
        "sections": [
          {
            "id": 20,
            "title": "الوحدة الثانية",
            "sort_order": 2,
            "items": [
              {"id": 202, "title": "الدرس 2", "position": 2},
              {"id": 201, "title": "الدرس 1", "position": 1}
            ]
          },
          {
            "id": 10,
            "title": "الوحدة الأولى",
            "sort_order": 1,
            "items": [
              {"id": 102, "title": "الدرس 2", "position": 2},
              {"id": 101, "title": "الدرس 1", "position": 1}
            ]
          }
        ]
      };

      final course = CourseModel.fromJson(json);

      expect(course.mustPassQuiz, isTrue);
      expect(course.sections.length, 2);
      expect(course.sections[0].id, 10);
      expect(course.sections[1].id, 20);
      expect(course.sections[0].items[0].id, 101);
      expect(course.sections[0].items[1].id, 102);
    });

    test('LockReasonHelper returns correct Arabic phrases for all reasons', () {
      expect(LockReasonHelper.getReasonArabicMessage("not_started"), "المحتوى لسه ما بدأش");
      expect(LockReasonHelper.getReasonArabicMessage("ended"), "وقت المحتوى خلّص");
      expect(LockReasonHelper.getReasonArabicMessage("quiz_item"), "ده امتحان، ما يتفتحش كفيديو");
      expect(LockReasonHelper.getReasonArabicMessage("no_quiz"), "الامتحان لسه مش متجهز");
      expect(LockReasonHelper.getReasonArabicMessage("video_not_opened"), "يجب فتح ومشاهدة الفيديو أولاً لتمكين الاختبار");
      expect(LockReasonHelper.getReasonArabicMessage("not_enrolled"), "يجب الاشتراك في الكورس أولاً");
      expect(LockReasonHelper.getReasonArabicMessage("previous_quiz_required"), "يجب حل الاختبار السابق أولاً");
      expect(LockReasonHelper.getReasonArabicMessage("previous_quiz_not_passed"), "يجب اجتياز الاختبار السابق أولاً");
      expect(LockReasonHelper.getReasonArabicMessage("previous_video_required"), "يجب مشاهدة الفيديو السابق أولاً");
    });
  });
}
