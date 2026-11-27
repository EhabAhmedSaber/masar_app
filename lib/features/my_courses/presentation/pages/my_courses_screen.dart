import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/masar_badge.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_empty_widget.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import '../cubit/my_courses_cubit.dart';

class MyCoursesScreen extends StatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  State<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends State<MyCoursesScreen> {
  String _activeTab = 'active';

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() {
    context.read<MyCoursesCubit>().fetchMyCourses(status: _activeTab);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.tabMyCourses),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Segmented Tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildTabButton(
                      title: AppStrings.activeCourses,
                      tabKey: 'active',
                    ),
                  ),
                  Expanded(
                    child: _buildTabButton(
                      title: AppStrings.completedCourses,
                      tabKey: 'completed',
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Courses List
          Expanded(
            child: BlocBuilder<MyCoursesCubit, MyCoursesState>(
              builder: (context, state) {
                if (state is MyCoursesLoading) {
                  return _buildLoading();
                } else if (state is MyCoursesError) {
                  return MasarErrorWidget(
                    message: state.message,
                    onRetry: _fetch,
                  );
                } else if (state is MyCoursesLoaded) {
                  if (state.courses.isEmpty) {
                    return MasarEmptyWidget(
                      title: _activeTab == 'active'
                          ? 'لا توجد كورسات جارية'
                          : 'لم تكمل أي كورس بعد',
                      subtitle: _activeTab == 'active'
                          ? 'اشترك في كورساتك المفضلة وابدأ التعلم الآن'
                          : 'واصل دراستك واجتز الاختبارات لإنهاء الكورسات بنجاح',
                      actionText: 'تصفح الكورسات',
                      onAction: () => context.push('/courses'),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(18),
                    itemCount: state.courses.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final course = state.courses[index];
                      final progress = course.progressPercent;

                      return MasarCard(
                        onTap: () => context.push('/courses/${course.id}'),
                        borderRadius: 16,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Thumbnail
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: const BoxDecoration(
                                  gradient: AppColors.primaryGradient,
                                ),
                                child: course.thumbnailUrl != null &&
                                        course.thumbnailUrl!.trim().isNotEmpty
                                    ? Image.network(
                                        course.thumbnailUrl!.trim(),
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Center(
                                          child: Icon(
                                            Icons.school_rounded,
                                            color: AppColors.textWhite,
                                            size: 36,
                                          ),
                                        ),
                                      )
                                    : const Center(
                                        child: Icon(
                                          Icons.school_rounded,
                                          color: AppColors.textWhite,
                                          size: 36,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 14),

                            // Details
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    course.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    course.instructorName ?? 'أستاذ المادة',
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),

                                  // Progress
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${AppStrings.progress}: ${progress.toInt()}%',
                                        style: const TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      if (progress >= 100)
                                        const MasarBadge(
                                          text: AppStrings.completed,
                                          variant: MasarBadgeVariant.success,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: progress / 100.0,
                                      backgroundColor: AppColors.surfaceVariant,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        AppColors.primary,
                                      ),
                                      minHeight: 6,
                                    ),
                                  ),
                                  if (course.currentLesson != null) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primarySurface,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.play_circle_fill_rounded,
                                            size: 14,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              'الدرس الحالي: ${course.currentLesson!.title}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: 'Cairo',
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primaryDark,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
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

  Widget _buildTabButton({
    required String title,
    required String tabKey,
  }) {
    final isSelected = _activeTab == tabKey;

    return InkWell(
      onTap: () {
        if (_activeTab != tabKey) {
          setState(() {
            _activeTab = tabKey;
          });
          _fetch();
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return ListView.separated(
      padding: const EdgeInsets.all(18),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (_, __) =>
          const MasarShimmer(width: double.infinity, height: 90, borderRadius: 16),
    );
  }
}
