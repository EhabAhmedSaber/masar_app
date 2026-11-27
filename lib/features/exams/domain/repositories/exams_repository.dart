import 'package:masar_app/features/exams/data/models/exam_model.dart';

abstract class ExamsRepository {
  Future<List<ExamModel>> getExams({String? status});
  Future<int> startExam(int examId);
}
