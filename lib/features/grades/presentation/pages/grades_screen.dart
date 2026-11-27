import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_empty_widget.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import 'package:masar_app/features/grades/data/models/grades_model.dart';

class GradesScreen extends StatefulWidget {
  const GradesScreen({super.key});

  @override
  State<GradesScreen> createState() => _GradesScreenState();
}

class _GradesScreenState extends State<GradesScreen> {
  @override
  void initState() {
    super.initState();
    context.read<GradesCubit>().fetchGrades();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.myGrades),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: BlocBuilder<GradesCubit, GradesState>(
        builder: (context, state) {
          if (state is GradesLoading) {
            return _buildLoading();
          } else if (state is GradesError) {
            return MasarErrorWidget(
              message: state.message,
              onRetry: () => context.read<GradesCubit>().fetchGrades(),
            );
          } else {
            final summary = (state as GradesLoaded).summary;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Analytics Cards Row
                  Row(
                    children: [
                      Expanded(
                        child: MasarCard(
                          gradient: AppColors.primaryGradient,
                          borderRadius: 18,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.analytics_rounded,
                                color: AppColors.textWhite,
                                size: 24,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'المعدل العام',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12,
                                  color: AppColors.textWhite,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${summary.averageScore.toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textWhite,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: MasarCard(
                          gradient: AppColors.goldGradient,
                          borderRadius: 18,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: AppColors.textWhite,
                                size: 24,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'أعلى نتيجة',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12,
                                  color: AppColors.textWhite,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${summary.highestScore.toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textWhite,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // History Title
                  const Text(
                    'نتائج الاختبارات والامتحانات',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (summary.results.isEmpty) ...[
                    MasarEmptyWidget(
                      title: 'لا توجد نتائج مسجلة بعد',
                      subtitle: 'أكمل اختبارات الدروس وامتحاناتك لتظهر تقييماتك هنا',
                    ),
                  ] else ...[
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: summary.results.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = summary.results[index];
                        final percent = item.scorePercent > 0
                            ? item.scorePercent
                            : (item.totalScore > 0
                                ? (item.score / item.totalScore) * 100
                                : 0.0);
                        final isPassed = item.isPassed || percent >= 50;

                        return MasarCard(
                          borderRadius: 14,
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isPassed
                                      ? AppColors.primarySurface
                                      : AppColors.errorSurface,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Icon(
                                    isPassed
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.cancel_outlined,
                                    color: isPassed
                                        ? AppColors.primary
                                        : AppColors.error,
                                    size: 22,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        if (item.courseTitle != null &&
                                            item.courseTitle!.isNotEmpty) ...[
                                          Text(
                                            item.courseTitle!,
                                            style: const TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 11,
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const Text(
                                            ' • ',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textTertiary,
                                            ),
                                          ),
                                        ],
                                        if (item.date != null)
                                          Text(
                                            '${item.date!.year}-${item.date!.month.toString().padLeft(2, '0')}-${item.date!.day.toString().padLeft(2, '0')}',
                                            style: const TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 11,
                                              color: AppColors.textTertiary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${percent.toInt()}%',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: isPassed
                                          ? AppColors.primary
                                          : AppColors.error,
                                    ),
                                  ),
                                  Text(
                                    isPassed ? 'ناجح' : 'راسب',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isPassed
                                          ? AppColors.success
                                          : AppColors.error,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: const [
          MasarShimmer(width: double.infinity, height: 110, borderRadius: 18),
          SizedBox(height: 24),
          MasarShimmer(width: 180, height: 24, borderRadius: 8),
          SizedBox(height: 14),
          MasarShimmer(width: double.infinity, height: 60, borderRadius: 14),
          SizedBox(height: 10),
          MasarShimmer(width: double.infinity, height: 60, borderRadius: 14),
        ],
      ),
    );
  }
}
