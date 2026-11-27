import 'package:flutter_test/flutter_test.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/exams/data/models/exam_model.dart';

void main() {
  group('Timed Exam Tests', () {
    test('ExamModel parses section object when present', () {
      final json = {
        "id": 1,
        "title": "امتحان نصف الفصل",
        "status": "available",
        "quiz_id": 42,
        "section": {"id": 10, "title": "الوحدة الأولى"},
        "starts_at": "2026-11-01T10:00:00Z",
        "ends_at": "2026-11-30T10:00:00Z",
        "duration_seconds": 3600,
        "passing_score": 60.0,
        "attempt": null,
      };

      final exam = ExamModel.fromJson(json);

      expect(exam.id, 1);
      expect(exam.title, "امتحان نصف الفصل");
      expect(exam.status, "available");
      expect(exam.quizId, 42);
      expect(exam.sectionId, 10);
      expect(exam.sectionTitle, "الوحدة الأولى");
      expect(exam.durationMinutes, 60);
      expect(exam.durationSeconds, 3600);
      expect(exam.passingScore, 60.0);
      expect(exam.attempt, isNull);
      expect(exam.hasSubmittedAttempt, isFalse);
    });

    test('ExamModel parses section as null when absent or null', () {
      final json = {
        "id": 2,
        "title": "امتحان عام شامل",
        "status": "available",
        "quiz_id": 43,
        "section": null,
        "starts_at": null,
        "ends_at": null,
        "duration_seconds": 1800,
        "passing_score": 50.0,
        "attempt": null,
      };

      final exam = ExamModel.fromJson(json);

      expect(exam.id, 2);
      expect(exam.sectionId, isNull);
      expect(exam.sectionTitle, isNull);
      expect(exam.durationMinutes, 30);
    });

    test('ExamModel handles submitted attempt properly', () {
      final json = {
        "id": 3,
        "title": "امتحان منتهي المحاولة",
        "status": "completed",
        "quiz_id": 44,
        "section": {"id": 10, "title": "الوحدة الأولى"},
        "attempt": {
          "id": 100,
          "score_percent": 85.0,
          "correct_count": 17,
          "total_score": 20,
          "submitted_at": "2026-11-05T12:00:00Z",
          "status": "completed",
        },
      };

      final exam = ExamModel.fromJson(json);

      expect(exam.status, "completed");
      expect(exam.hasSubmittedAttempt, isTrue);
      expect(exam.scorePercent, 85.0);
      expect(exam.isAvailable, isFalse);
    });

    test('ExamModel detects upcoming when current time is before starts_at', () {
      final futureDate =
          DateTime.now().add(const Duration(days: 3)).toIso8601String();
      final json = {
        "id": 4,
        "title": "امتحان مستقبلي",
        "status": "available",
        "starts_at": futureDate,
        "ends_at": DateTime.now().add(const Duration(days: 4)).toIso8601String(),
      };

      final exam = ExamModel.fromJson(json);

      expect(exam.isUpcoming, isTrue);
      expect(exam.isAvailable, isFalse);
      expect(exam.status, "upcoming");
    });

    test('ExamModel detects missed when current time is after ends_at', () {
      final pastDate =
          DateTime.now().subtract(const Duration(days: 2)).toIso8601String();
      final json = {
        "id": 5,
        "title": "امتحان منتهي الموعد",
        "status": "available",
        "starts_at": DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
        "ends_at": pastDate,
      };

      final exam = ExamModel.fromJson(json);

      expect(exam.isMissed, isTrue);
      expect(exam.isAvailable, isFalse);
      expect(exam.status, "missed");
    });

    test('ExamStartResponseModel parses response correctly', () {
      final json = {
        "attempt_id": 501,
        "started_at": "2026-11-06T09:00:00Z",
        "exam": {
          "id": 1,
          "title": "امتحان نصف الفصل",
          "status": "available",
          "section": {"id": 10, "title": "الوحدة الأولى"},
        },
        "quiz": {
          "id": 42,
          "title": "أسئلة الامتحان",
          "questions": [],
        },
      };

      final response = ExamStartResponseModel.fromJson(json);

      expect(response.attemptId, 501);
      expect(response.startedAt, isNotNull);
      expect(response.exam, isNotNull);
      expect(response.exam!.id, 1);
      expect(response.exam!.sectionTitle, "الوحدة الأولى");
      expect(response.quiz, isNotNull);
      expect(response.quiz!['title'], "أسئلة الامتحان");
    });

    test('CourseSectionModel separates section exams from items', () {
      final json = {
        "id": 10,
        "title": "الوحدة الأولى",
        "items": [
          {"id": 101, "title": "الدرس الأول", "order": 1, "is_locked": false},
          {"id": 102, "title": "الدرس الثاني", "order": 2, "is_locked": true},
        ],
        "exams": [
          {
            "id": 201,
            "title": "امتحان الوحدة الأولى",
            "status": "available",
            "starts_at": "2026-11-01T00:00:00Z",
            "ends_at": "2026-11-30T00:00:00Z",
          }
        ],
      };

      final section = CourseSectionModel.fromJson(json);

      expect(section.items.length, 2);
      expect(section.items.map((i) => i.id).toList(), [101, 102]);
      expect(section.exams.length, 1);
      expect(section.exams.first.id, 201);
      expect(section.exams.first.sectionId, 10);
      expect(section.exams.first.sectionTitle, "الوحدة الأولى");
      // Timed exam is not inside items
      expect(section.items.any((i) => i.id == 201), isFalse);
    });

    test('Curriculum routes section exams to section and unassigned to rootExams', () {
      final json = {
        "sections": [
          {
            "id": 10,
            "title": "الوحدة الأولى",
            "items": [
              {"id": 101, "title": "درس 1"},
            ],
            "exams": [],
          },
          {
            "id": 20,
            "title": "الوحدة الثانية",
            "items": [
              {"id": 102, "title": "درس 2"},
            ],
            "exams": [],
          }
        ],
        "exams": [
          {
            "id": 301,
            "title": "امتحان الوحدة الأولى",
            "section": {"id": 10, "title": "الوحدة الأولى"},
          },
          {
            "id": 302,
            "title": "الامتحان النهائي الشامل",
            "section": null,
          }
        ]
      };

      final curriculum = CourseCurriculumModel.fromJson(json);

      // Section 10 received exam 301
      expect(curriculum.sections[0].exams.length, 1);
      expect(curriculum.sections[0].exams.first.id, 301);

      // Section 20 has 0 exams
      expect(curriculum.sections[1].exams.length, 0);

      // Root exams only contains exam 302 without a section
      expect(curriculum.rootExams.length, 1);
      expect(curriculum.rootExams.first.id, 302);
    });
  });
}

