import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../models/exam_model.dart';

abstract class ExamsRemoteDataSource {
  Future<List<ExamModel>> getExams({String? status});
  Future<int> startExam(int examId);
}

class ExamsRemoteDataSourceImpl implements ExamsRemoteDataSource {
  final ApiClient apiClient;

  ExamsRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<ExamModel>> getExams({String? status}) async {
    dynamic response;
    try {
      final Map<String, dynamic> params = {};
      if (status != null && status.isNotEmpty) {
        params['status'] = status;
      }
      response = await apiClient.get(
        ApiEndpoints.exams,
        queryParameters: params.isNotEmpty ? params : null,
      );
    } catch (_) {
      // Fallback: try fetching without query parameters
      response = await apiClient.get(ApiEndpoints.exams);
    }

    List rawList = [];
    if (response is List) {
      rawList = response;
    } else if (response is Map) {
      final map = response as Map<String, dynamic>;
      if (map['data'] is List) {
        rawList = map['data'] as List;
      } else if (map['data'] is Map) {
        final dataMap = map['data'] as Map;
        if (dataMap['exams'] is List) {
          rawList = dataMap['exams'] as List;
        } else if (dataMap['data'] is List) {
          rawList = dataMap['data'] as List;
        } else if (dataMap['items'] is List) {
          rawList = dataMap['items'] as List;
        } else if (status != null && dataMap[status] is List) {
          rawList = dataMap[status] as List;
        } else {
          for (final val in dataMap.values) {
            if (val is List) {
              rawList.addAll(val);
            }
          }
        }
      } else if (map['exams'] is List) {
        rawList = map['exams'] as List;
      } else if (map['items'] is List) {
        rawList = map['items'] as List;
      }
    }

    final allExams = rawList
        .whereType<Map>()
        .map((item) => ExamModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    if (allExams.isEmpty) {
      try {
        final coursesRes = await apiClient.get(ApiEndpoints.courses);
        List coursesList = [];
        if (coursesRes is Map && coursesRes['courses'] is List) {
          coursesList = coursesRes['courses'] as List;
        } else if (coursesRes is Map && coursesRes['data'] is List) {
          coursesList = coursesRes['data'] as List;
        } else if (coursesRes is List) {
          coursesList = coursesRes;
        }

        for (final c in coursesList) {
          if (c is Map && c['id'] != null) {
            final courseDetails =
                await apiClient.get(ApiEndpoints.courseDetails(c['id']));
            if (courseDetails is Map) {
              final Map courseData = courseDetails['data'] is Map
                  ? courseDetails['data'] as Map
                  : courseDetails;
              final courseTitle =
                  c['title']?.toString() ?? courseData['title']?.toString();

              // 1. Root exams
              if (courseData['exams'] is List) {
                for (final e in courseData['exams']) {
                  if (e is Map) {
                    final em = ExamModel.fromJson(Map<String, dynamic>.from(e));
                    allExams.add(em.copyWith(
                      courseTitle: em.courseTitle ?? courseTitle,
                    ));
                  }
                }
              }

              // 2. Section exams
              if (courseData['sections'] is List) {
                for (final sec in courseData['sections']) {
                  if (sec is Map) {
                    final secId = int.tryParse(sec['id']?.toString() ?? '');
                    final secTitle =
                        sec['title']?.toString() ?? sec['name']?.toString();
                    if (sec['exams'] is List) {
                      for (final e in sec['exams']) {
                        if (e is Map) {
                          final em =
                              ExamModel.fromJson(Map<String, dynamic>.from(e));
                          allExams.add(em.copyWith(
                            courseTitle: em.courseTitle ?? courseTitle,
                            sectionId: em.sectionId ?? secId,
                            sectionTitle: em.sectionTitle ?? secTitle,
                          ));
                        }
                      }
                    }
                  }
                }
              }

              // 3. Fallback for lessons with quizzes
              if (courseData['lessons'] is List) {
                for (final l in courseData['lessons']) {
                  if (l is Map && l['quiz'] is Map) {
                    final q = l['quiz'] as Map;
                    final examId = int.tryParse(l['id']?.toString() ?? '0') ??
                        int.tryParse(q['id']?.toString() ?? '0') ??
                        0;
                    final bool isAnswered = q['answered'] == true;
                    final double? scoreVal =
                        (q['best_score'] as num?)?.toDouble();

                    String examStatus = 'available';
                    if (isAnswered) {
                      examStatus = 'completed';
                    }

                    allExams.add(ExamModel(
                      id: examId,
                      title: q['title']?.toString() ?? 'اختبار الدرس',
                      courseTitle: courseTitle,
                      durationMinutes: (int.tryParse(
                                  q['duration_seconds']?.toString() ?? '600') ??
                              600) ~/
                          60,
                      status: examStatus,
                      questionsCount: int.tryParse(
                              q['questions_count']?.toString() ?? '1') ??
                          1,
                      score: scoreVal,
                      scorePercent: scoreVal,
                    ));
                  }
                }
              }
            }
          }
        }
      } catch (_) {}
    }

    if (status != null && status.isNotEmpty) {
      final filtered = allExams
          .where((e) => e.status.toLowerCase() == status.toLowerCase())
          .toList();
      return filtered.isNotEmpty ? filtered : allExams;
    }

    return allExams;
  }

  @override
  Future<int> startExam(int examId) async {
    final response = await apiClient.post(ApiEndpoints.startExam(examId));
    Map<String, dynamic> data = {};
    if (response is Map) {
      if (response['data'] is Map) {
        data = Map<String, dynamic>.from(response['data'] as Map);
      } else {
        data = Map<String, dynamic>.from(response);
      }
    }
    return int.tryParse(data['attempt_id']?.toString() ??
            data['id']?.toString() ??
            '0') ??
        0;
  }
}
