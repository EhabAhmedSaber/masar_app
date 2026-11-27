import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/masar_badge.dart';
import '../../../../core/widgets/masar_button.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_empty_widget.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import '../cubit/exams_cubit.dart';

class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key});

  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> {
  String _activeStatus = 'available';

  final List<Map<String, String>> _statusTabs = [
    {'key': 'available', 'label': AppStrings.availableExams},
    {'key': 'upcoming', 'label': AppStrings.upcomingExams},
    {'key': 'completed', 'label': AppStrings.completedExams},
    {'key': 'missed', 'label': AppStrings.missedExams},
  ];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() {
    context.read<ExamsCubit>().fetchExams(status: _activeStatus);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.tabExams),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Horizontal status tabs
          SizedBox(
            height: 48,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              scrollDirection: Axis.horizontal,
              itemCount: _statusTabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final tab = _statusTabs[index];
                final isSelected = _activeStatus == tab['key'];

                return InkWell(
                  onTap: () {
                    if (!isSelected) {
                      setState(() {
                        _activeStatus = tab['key']!;
                      });
                      _fetch();
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      tab['label']!,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected
                            ? AppColors.textWhite
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Exams List
          Expanded(
            child: BlocBuilder<ExamsCubit, ExamsState>(
              builder: (context, state) {
                if (state is ExamsLoading) {
                  return _buildLoading();
                } else if (state is ExamsError) {
                  return MasarErrorWidget(
                    message: state.message,
                    onRetry: _fetch,
                  );
                } else if (state is ExamsLoaded) {
                  if (state.exams.isEmpty) {
                    return MasarEmptyWidget(
                      title: 'لا توجد امتحانات في هذا القسم',
                      subtitle: 'ستظهر هنا الامتحانات المقررة عليك فور إضافتها',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    itemCount: state.exams.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final exam = state.exams[index];

                      return MasarCard(
                        borderRadius: 16,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      if (exam.courseTitle != null &&
                                          exam.courseTitle!.isNotEmpty)
                                        MasarBadge(
                                          text: exam.courseTitle!,
                                          variant: MasarBadgeVariant.primary,
                                        ),
                                      if (exam.sectionTitle != null &&
                                          exam.sectionTitle!.isNotEmpty)
                                        MasarBadge(
                                          text: exam.sectionTitle!,
                                          variant: MasarBadgeVariant.accent,
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.timer_outlined,
                                      size: 14,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${exam.durationMinutes} دقيقة',
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              exam.title,
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (exam.description != null &&
                                exam.description!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                exam.description!,
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                            if (exam.startAt != null || exam.endAt != null) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_month_outlined,
                                    size: 14,
                                    color: AppColors.textTertiary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    exam.startAt != null
                                        ? 'الموعد: ${exam.startAt!.month}/${exam.startAt!.day}'
                                        : 'متاح للطلاب',
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 11,
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                const Icon(
                                  Icons.help_outline_rounded,
                                  size: 14,
                                  color: AppColors.textTertiary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  exam.questionsCount > 0
                                      ? '${exam.questionsCount} سؤال'
                                      : 'اختبار إلكتروني',
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 12,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                                const Spacer(),
                                if (exam.status == 'available')
                                  MasarButton(
                                    text: AppStrings.startExam,
                                    width: 120,
                                    height: 38,
                                    onPressed: () async {
                                      final now = DateTime.now();
                                      if (exam.isUpcoming ||
                                          exam.status == 'upcoming' ||
                                          (exam.startAt != null &&
                                              now.isBefore(exam.startAt!))) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'هذا الامتحان لم يبدأ بعد',
                                              style: TextStyle(
                                                  fontFamily: 'Cairo'),
                                            ),
                                            backgroundColor: AppColors.info,
                                            behavior:
                                                SnackBarBehavior.floating,
                                          ),
                                        );
                                        return;
                                      }
                                      if (exam.isMissed ||
                                          exam.status == 'missed' ||
                                          (exam.endAt != null &&
                                              now.isAfter(exam.endAt!))) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'انتهى موعد هذا الامتحان',
                                              style: TextStyle(
                                                  fontFamily: 'Cairo'),
                                            ),
                                            backgroundColor: AppColors.error,
                                            behavior:
                                                SnackBarBehavior.floating,
                                          ),
                                        );
                                        return;
                                      }
                                      if (exam.hasSubmittedAttempt ||
                                          exam.status == 'completed' ||
                                          exam.scorePercent != null) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'تم تسليم هذا الامتحان مسبقاً',
                                              style: TextStyle(
                                                  fontFamily: 'Cairo'),
                                            ),
                                            backgroundColor:
                                                AppColors.warning,
                                            behavior:
                                                SnackBarBehavior.floating,
                                          ),
                                        );
                                        return;
                                      }
                                      await context
                                          .read<ExamsCubit>()
                                          .startExam(exam.id);
                                      if (!context.mounted) return;
                                      context.push('/quiz/${exam.id}?is_exam=true');
                                    },
                                  )
                                else if (exam.status == 'completed' ||
                                    exam.score != null ||
                                    exam.scorePercent != null)
                                  MasarBadge(
                                    text: exam.scorePercent != null
                                        ? 'تم التسليم (${exam.scorePercent!.toInt()}%)'
                                        : 'مكتمل',
                                    variant: MasarBadgeVariant.success,
                                  )
                                else if (exam.status == 'missed')
                                  const MasarBadge(
                                    text: 'انتهى موعد الامتحان',
                                    variant: MasarBadgeVariant.error,
                                  )
                                else
                                  const MasarBadge(
                                    text: 'قادم قريباً',
                                    variant: MasarBadgeVariant.neutral,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                }
                return const SizedBox();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) =>
          const MasarShimmer(width: double.infinity, height: 110, borderRadius: 16),
    );
  }
}
