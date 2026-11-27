import 'package:masar_app/core/utils/lock_reason_helper.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/quizzes/data/models/quiz_model.dart';

void main() {
  print('=== STARTING UNIT VERIFICATION ===');

  // Test 1: Empty kind treats as video
  final vLesson = LessonModel.fromJson({
    "id": 1,
    "title": "درس فيديو 1",
    "kind": "",
    "section_id": "4",
    "video_url": "https://youtube.com/watch?v=123",
    "description": "وصف الفيديو",
    "attachments": ["book.pdf"],
    "access": {"content_locked": false, "video_locked": false}
  });
  assert(vLesson.kind == 'video', 'Kind should be video');
  assert(vLesson.isVideoKind == true, 'isVideoKind should be true');
  assert(vLesson.isQuizKind == false, 'isQuizKind should be false');
  assert(vLesson.sectionId == 4, 'sectionId should be 4');
  assert(vLesson.videoUrl != null, 'videoUrl should not be null');
  assert(vLesson.description == 'وصف الفيديو', 'description should match');
  assert(vLesson.attachments.length == 1, 'attachments length should be 1');
  print('Test 1 Passed: Empty kind is treated as video');

  // Test 2: Quiz kind has null videoUrl and empty attachments
  final qLesson = LessonModel.fromJson({
    "id": 2,
    "title": "امتحان الوحدة",
    "kind": "quiz",
    "section_id": 4,
    "video": {"url": "https://youtube.com/watch?v=123"},
    "description": "تعليمات",
    "attachments": ["paper.pdf"],
    "access": {"content_locked": false, "video_locked": false}
  });
  assert(qLesson.kind == 'quiz', 'Kind should be quiz');
  assert(qLesson.isQuizKind == true, 'isQuizKind should be true');
  assert(qLesson.videoUrl == null, 'videoUrl should be null for quiz');
  assert(qLesson.attachments.isEmpty, 'attachments should be empty for quiz');
  assert(qLesson.description == 'تعليمات', 'description should match');
  print('Test 2 Passed: Quiz kind returns null videoUrl and empty attachments');

  // Test 3: Locked content masks description to null and attachments to empty
  final lockedLesson = LessonModel.fromJson({
    "id": 3,
    "title": "درس مقفل",
    "kind": "video",
    "description": "هذا الوصف سري",
    "attachments": ["secret.pdf"],
    "access": {
      "content_locked": true,
      "video_locked": true,
      "video_reason": "not_started"
    }
  });
  assert(lockedLesson.isLocked == true, 'Lesson should be locked');
  assert(lockedLesson.description == null, 'Description must be null when locked');
  assert(lockedLesson.attachments.isEmpty, 'Attachments must be empty when locked');
  assert(lockedLesson.lockReason == 'not_started', 'Reason should be not_started');
  assert(lockedLesson.videoMessage == 'المحتوى لسه ما بدأش', 'Message should be Arabic text');
  print('Test 3 Passed: Locked content masks description and attachments');

  // Test 4: Starts at in future locks with not_started
  final futureLesson = LessonModel.fromJson({
    "id": 4,
    "title": "درس مستقبلي",
    "starts_at": DateTime.now().add(const Duration(days: 2)).toIso8601String(),
    "access": {"content_locked": false}
  });
  assert(futureLesson.isLocked == true, 'Future lesson should be locked');
  assert(futureLesson.lockReason == 'not_started', 'Reason should be not_started');
  assert(futureLesson.videoMessage == 'المحتوى لسه ما بدأش');
  print('Test 4 Passed: starts_at in future automatically locks with not_started');

  // Test 5: Ends at in past locks with ended
  final pastLesson = LessonModel.fromJson({
    "id": 5,
    "title": "امتحان منتهي",
    "kind": "quiz",
    "ends_at": DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
    "access": {"content_locked": false}
  });
  assert(pastLesson.isLocked == true, 'Past lesson should be locked');
  assert(pastLesson.lockReason == 'ended', 'Reason should be ended');
  assert(pastLesson.videoMessage == 'وقت المحتوى خلّص');
  print('Test 5 Passed: ends_at in past automatically locks with ended');

  // Test 6: QuizNextLessonModel parses kind and section_id
  final nextL = QuizNextLessonModel.fromJson({
    "id": 6,
    "title": "امتحان الدرس 2",
    "position": 2,
    "kind": "quiz",
    "section_id": "8"
  });
  assert(nextL.id == 6);
  assert(nextL.isQuiz == true);
  assert(nextL.kind == 'quiz');
  assert(nextL.sectionId == 8);
  print('Test 6 Passed: QuizNextLessonModel correctly parses kind and section_id');

  // Test 7: CourseModel parses must_pass_quiz and sorts sections
  final course = CourseModel.fromJson({
    "id": 1,
    "title": "دورة كاملة",
    "must_pass_quiz": 1,
    "sections": [
      {
        "id": 2,
        "title": "الوحدة 2",
        "sort_order": 2,
        "items": [
          {"id": 202, "position": 2},
          {"id": 201, "position": 1}
        ]
      },
      {
        "id": 1,
        "title": "الوحدة 1",
        "sort_order": 1,
        "items": [
          {"id": 102, "position": 2},
          {"id": 101, "position": 1}
        ]
      }
    ]
  });
  assert(course.mustPassQuiz == true, 'mustPassQuiz should be true');
  assert(course.sections[0].id == 1, 'Section 1 should be first');
  assert(course.sections[1].id == 2, 'Section 2 should be second');
  assert(course.sections[0].items[0].id == 101, 'Lesson 101 should be first in section 1');
  assert(course.sections[0].items[1].id == 102, 'Lesson 102 should be second in section 1');
  print('Test 7 Passed: CourseModel must_pass_quiz and section/item sorting');

  // Test 8: LockReasonHelper messages
  assert(LockReasonHelper.getReasonArabicMessage('quiz_item') == 'ده امتحان، ما يتفتحش كفيديو');
  assert(LockReasonHelper.getReasonArabicMessage('no_quiz') == 'الامتحان لسه مش متجهز');
  assert(LockReasonHelper.getReasonArabicMessage('video_not_opened') == 'يجب فتح ومشاهدة الفيديو أولاً لتمكين الاختبار');
  print('Test 8 Passed: LockReasonHelper Arabic messages verified');

  print('=== ALL 8 VERIFICATIONS PASSED SUCCESSFULLY ===');
}
