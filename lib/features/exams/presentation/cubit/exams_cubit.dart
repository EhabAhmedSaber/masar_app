import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/exam_model.dart';
import '../../domain/repositories/exams_repository.dart';

abstract class ExamsState {
  const ExamsState();
}

class ExamsInitial extends ExamsState {
  const ExamsInitial();
}

class ExamsLoading extends ExamsState {
  const ExamsLoading();
}

class ExamsLoaded extends ExamsState {
  final List<ExamModel> exams;
  final String activeStatus;

  const ExamsLoaded({required this.exams, required this.activeStatus});
}

class ExamsError extends ExamsState {
  final String message;
  const ExamsError(this.message);
}

class ExamsCubit extends Cubit<ExamsState> {
  final ExamsRepository repository;

  ExamsCubit({required this.repository}) : super(const ExamsInitial());

  Future<void> fetchExams({String status = 'available'}) async {
    emit(const ExamsLoading());
    try {
      final exams = await repository.getExams(status: status);
      emit(ExamsLoaded(exams: exams, activeStatus: status));
    } catch (e) {
      emit(ExamsError(e.toString()));
    }
  }

  Future<int?> startExam(int examId) async {
    try {
      return await repository.startExam(examId);
    } catch (_) {
      return null;
    }
  }
}
