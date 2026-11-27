import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class GradeItemModel {
  final int id;
  final String title;
  final double score;
  final double totalScore;
  final double scorePercent;
  final int correctCount;
  final int wrongCount;
  final bool isPassed;
  final String? courseTitle;
  final String? type;
  final DateTime? date;

  const GradeItemModel({
    required this.id,
    required this.title,
    required this.score,
    required this.totalScore,
    this.scorePercent = 0.0,
    this.correctCount = 0,
    this.wrongCount = 0,
    this.isPassed = false,
    this.courseTitle,
    this.type,
    this.date,
  });

  factory GradeItemModel.fromJson(Map<String, dynamic> json) {
    final double percent = (json['score_percent'] as num?)?.toDouble() ??
        (json['percentage'] as num?)?.toDouble() ??
        0.0;

    final int correct = (json['correct_count'] as num?)?.toInt() ??
        (json['score'] as num?)?.toInt() ??
        0;

    final int wrong = (json['wrong_count'] as num?)?.toInt() ?? 0;
    final int total = (correct + wrong) > 0
        ? (correct + wrong)
        : ((json['total_score'] as num?)?.toInt() ?? (percent > 0 ? 1 : 0));

    final bool passed = json['passed'] == true ||
        json['is_passed'] == true ||
        percent >= 50.0;

    String? course;
    if (json['course'] is Map) {
      course = json['course']['title']?.toString();
    } else {
      course = json['course_title']?.toString();
    }

    final dateStr = json['submitted_at'] ??
        json['started_at'] ??
        json['created_at'] ??
        json['date'];

    return GradeItemModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? json['name']?.toString() ?? 'اختبار',
      score: correct.toDouble(),
      totalScore: total.toDouble(),
      scorePercent: percent,
      correctCount: correct,
      wrongCount: wrong,
      isPassed: passed,
      courseTitle: course,
      type: json['type']?.toString(),
      date: dateStr != null ? DateTime.tryParse(dateStr.toString()) : null,
    );
  }
}

class GradesSummaryModel {
  final double averageScore;
  final double highestScore;
  final int completedTestsCount;
  final int passedTestsCount;
  final List<GradeItemModel> results;

  const GradesSummaryModel({
    this.averageScore = 0.0,
    this.highestScore = 0.0,
    this.completedTestsCount = 0,
    this.passedTestsCount = 0,
    this.results = const [],
  });

  factory GradesSummaryModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data =
        json.containsKey('data') && json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;

    List<GradeItemModel> list = [];
    final dynamic rawList = data['recent'] ?? data['results'] ?? data['grades'];
    if (rawList is List) {
      list = rawList
          .map((item) => GradeItemModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    return GradesSummaryModel(
      averageScore: (data['average'] as num?)?.toDouble() ??
          (data['average_score'] as num?)?.toDouble() ??
          0.0,
      highestScore: (data['highest'] as num?)?.toDouble() ??
          (data['highest_score'] as num?)?.toDouble() ??
          0.0,
      completedTestsCount: int.tryParse(data['completed']?.toString() ??
              data['completed_count']?.toString() ??
              list.length.toString()) ??
          list.length,
      passedTestsCount: int.tryParse(data['passed']?.toString() ?? '0') ?? 0,
      results: list,
    );
  }
}

// Grades Cubit
abstract class GradesState {
  const GradesState();
}

class GradesLoading extends GradesState {
  const GradesLoading();
}

class GradesLoaded extends GradesState {
  final GradesSummaryModel summary;
  const GradesLoaded(this.summary);
}

class GradesError extends GradesState {
  final String message;
  const GradesError(this.message);
}

class GradesCubit extends Cubit<GradesState> {
  final ApiClient apiClient;

  GradesCubit({required this.apiClient}) : super(const GradesLoading());

  Future<void> fetchGrades() async {
    emit(const GradesLoading());
    try {
      final response = await apiClient.get(ApiEndpoints.grades);
      final model = GradesSummaryModel.fromJson(response as Map<String, dynamic>);
      emit(GradesLoaded(model));
    } on ServerException catch (e) {
      emit(GradesError(e.message));
    } on NetworkException catch (e) {
      emit(GradesError(e.message));
    } catch (e) {
      emit(GradesError('تعذر تحميل سجل الدرجات: $e'));
    }
  }
}
