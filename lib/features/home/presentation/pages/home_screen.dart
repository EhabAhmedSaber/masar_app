import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/html_math_text.dart';
import '../../../../core/widgets/masar_badge.dart';
import '../../../../core/widgets/masar_button.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import '../../../../core/widgets/masar_filter_bottom_sheet.dart';
import '../../../../core/animations/scale_tap.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import '../../../margin/data/models/margin_model.dart';
import '../../data/models/home_data_model.dart';
import '../cubit/home_cubit.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    context.read<HomeCubit>().loadHomeData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => context.read<HomeCubit>().loadHomeData(),
          child: BlocBuilder<HomeCubit, HomeState>(
            builder: (context, state) {
              if (state is HomeLoading) {
                return _buildLoadingShimmer();
              } else if (state is HomeError) {
                return MasarErrorWidget(
                  message: state.message,
                  onRetry: () => context.read<HomeCubit>().loadHomeData(),
                );
              } else if (state is HomeLoaded) {
                return _buildContent(state);
              }
              return const SizedBox();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(HomeLoaded state) {
    final today = state.homeData.today;
    final continueItem = state.homeData.continueLearning;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with greeting and notifications
          _buildHeader(),
          const SizedBox(height: 18),

          // Search bar
          _buildSearchBar(state.categories),
          const SizedBox(height: 22),

          // ==========================================
          // 4 ORDERED BLOCKS
          // ==========================================

          // Block 1: كمّل من continue لو موجود. زرار واحد يفتح الحصة من آخر نقطة.
          if (continueItem != null) ...[
            _buildContinueLearningCard(continueItem),
            const SizedBox(height: 22),
          ],

          // Block 2: هامش الغلط من today.margin
          _buildMarginBlock(today?.margin),
          const SizedBox(height: 22),

          // Block 3: الامتحان لو today.exam موجود
          if (today?.exam != null) ...[
            TodayExamCard(exam: today!.exam!),
            const SizedBox(height: 22),
          ],

          // Block 4: الرصيد من today.wallet_balance وعرض الكورس إن وجد
          _buildWalletAndOfferBlock(state),
          const SizedBox(height: 26),

          // ==========================================
          // LEGACY SECTIONS (Categories & Recommended)
          // ==========================================
          // Categories Section
          if (state.categories.isNotEmpty) ...[
            _buildSectionHeader(
              title: AppStrings.categories,
              onViewAll: () => context.push('/categories', extra: state.categories),
            ),
            const SizedBox(height: 12),
            _buildCategoriesList(state.categories),
            const SizedBox(height: 26),
          ],

          // Recommended Courses Section
          if (state.courses.isNotEmpty) ...[
            _buildSectionHeader(
              title: AppStrings.recommendedCourses,
              onViewAll: () => context.push('/courses'),
            ),
            const SizedBox(height: 14),
            _buildCoursesList(state.courses),
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        String studentName = 'طالب مسار';
        if (authState is Authenticated) {
          studentName = authState.user.name;
        }

        return Row(
          children: [
            // Avatar
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primarySurface, width: 2),
              ),
              child: const Center(
                child: Icon(
                  Icons.person_rounded,
                  color: AppColors.textWhite,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Greeting text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'مرحباً بك، ',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        studentName,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'واصل رحلتك التعليمية وتفوق اليوم',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),

            // Notification button
            InkWell(
              onTap: () => context.push('/notifications'),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchBar(List<CategoryModel> categories) {
    return Row(
      children: [
        // Search Input Field Container
        Expanded(
          child: InkWell(
            onTap: () => context.push('/courses'),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: const [
                  Icon(
                    Icons.search_rounded,
                    color: AppColors.textTertiary,
                    size: 22,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AppStrings.searchPlaceholder,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),

        // Independent Filter Button
        ScaleTap(
          onTap: () {
            MasarFilterBottomSheet.show(
              context,
              categories: categories,
              onApply: ({categoryId, isFreeOnly = false, gradeLevelId}) {
                final params = <String, String>{};
                if (categoryId != null) params['category_id'] = categoryId.toString();
                if (isFreeOnly) params['free'] = '1';
                if (gradeLevelId != null) params['grade_level_id'] = gradeLevelId.toString();

                final uri = Uri(
                  path: '/courses',
                  queryParameters: params.isNotEmpty ? params : null,
                );
                context.push(uri.toString());
              },
            );
          },
          child: Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.tune_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContinueLearningCard(dynamic continueItem) {
    final title = continueItem.courseTitle ?? 'متابعة الكورس';
    final lesson = continueItem.lessonTitle ?? 'الدرس التالي';
    final double percent =
        (continueItem.progressPercent as num?)?.toDouble() ?? 45.0;

    return MasarCard(
      padding: EdgeInsets.zero,
      gradient: AppColors.cardBannerGradient,
      borderRadius: 20,
      child: Stack(
        children: [
          Positioned(
            left: -20,
            bottom: -20,
            child: Icon(
              Icons.menu_book_rounded,
              size: 130,
              color: Colors.white.withOpacity(0.06),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const MasarBadge(
                      text: 'كمّل',
                      variant: MasarBadgeVariant.accent,
                    ),
                    Text(
                      '${percent.toInt()}%',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textWhite,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  lesson,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: AppColors.textWhite.withOpacity(0.8),
                  ),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (percent / 100.0).clamp(0.0, 1.0),
                    backgroundColor: Colors.white.withOpacity(0.2),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.accent),
                    minHeight: 7,
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      if (continueItem.lessonId != null &&
                          continueItem.lessonId! > 0) {
                        context.push('/lessons/${continueItem.lessonId}');
                      } else {
                        context.push('/courses/${continueItem.courseId}');
                      }
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const Text(
                      'كمّل الحصة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarginBlock(MarginDataModel? margin) {
    final count = margin?.count ?? 0;
    final items = margin?.items ?? [];

    if (count == 0 || items.isEmpty) {
      return MasarCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        borderRadius: 16,
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: AppColors.successSurface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.success,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'مفيش غلطات مفتوحة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final displayItems = items.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_stories_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Text(
                  'هامش الغلط',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                MasarBadge(
                  text: '$count',
                  variant: MasarBadgeVariant.warning,
                ),
              ],
            ),
            if (count > 3)
              TextButton(
                onPressed: () => context.push('/margin'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'راجع الهامش',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: displayItems.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final item = displayItems[index];
            return ScaleTap(
              onTap: () {
                if (item.lessonId > 0) {
                  context.push('/lessons/${item.lessonId}');
                }
              },
              child: MasarCard(
                padding: const EdgeInsets.all(14),
                borderRadius: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.play_lesson_outlined,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item.lessonTitle,
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: AppColors.textTertiary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    HtmlMathText(
                      html: item.question,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (item.yourAnswer != null &&
                            item.yourAnswer!.trim().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.errorSurface,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'إجابتك: ${item.yourAnswer}',
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        if (item.correctAnswer != null &&
                            item.correctAnswer!.trim().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successSurface,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'الصحيحة: ${item.correctAnswer}',
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.success,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        if (count > 3) ...[
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: () => context.push('/margin'),
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: Text(
                'عرض كل الغلطات ($count)',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWalletAndOfferBlock(HomeLoaded state) {
    final today = state.homeData.today;
    final balance = today?.walletBalance ?? 0.0;
    final offer = today?.offer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Wallet balance card
        MasarCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          borderRadius: 16,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'رصيد المحفظة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    Text(
                      '${balance.toStringAsFixed(2)} ج.م',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.push('/wallet'),
                child: const Text(
                  'المحفظة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Offer Card only if offer is present (do not invent suggestions if null)
        if (offer != null) ...[
          const SizedBox(height: 12),
          MasarCard(
            padding: const EdgeInsets.all(16),
            borderRadius: 16,
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    MasarBadge(
                      text: 'عرض اليوم',
                      variant: MasarBadgeVariant.accent,
                    ),
                    Icon(
                      Icons.local_offer_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  offer.title,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (offer.description != null &&
                    offer.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    offer.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${offer.price} ج.م',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    MasarButton(
                      text: 'شراء الآن',
                      width: 120,
                      height: 40,
                      isLoading: state.isPurchasingOffer,
                      onPressed: () async {
                        final success = await context
                            .read<HomeCubit>()
                            .purchaseOffer(offer.id);
                        if (context.mounted) {
                          if (success) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('تم شراء الكورس بنجاح'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('فشل شراء الكورس، يرجى المحاولة لاحقاً'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required VoidCallback onViewAll,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        InkWell(
          onTap: onViewAll,
          child: Row(
            children: const [
              Text(
                AppStrings.viewAll,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(width: 4),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 12,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoriesList(List<CategoryModel> categories) {
    return SizedBox(
      height: 98,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final cat = categories[index];
          return InkWell(
            onTap: () => context.push('/courses?category_id=${cat.id}'),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 86,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: AppColors.primarySurface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCoursesList(List<CourseModel> courses) {
    if (courses.isEmpty) {
      return Container(
        height: 140,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: const Text(
          'لا توجد كورسات متاحة حالياً',
          style: TextStyle(
            fontFamily: 'Cairo',
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    return SizedBox(
      height: 240,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: courses.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final course = courses[index];
          return _buildCourseCard(course);
        },
      ),
    );
  }

  Widget _buildCourseCard(CourseModel course) {
    return MasarCard(
      onTap: () => context.push('/courses/${course.id}'),
      padding: EdgeInsets.zero,
      borderRadius: 18,
      child: SizedBox(
        width: 210,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail container
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
              child: Container(
                height: 110,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                ),
                child: Stack(
                  children: [
                    if (course.thumbnailUrl != null &&
                        course.thumbnailUrl!.trim().isNotEmpty)
                      Image.network(
                        course.thumbnailUrl!.trim(),
                        height: 110,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Icon(
                            Icons.school_rounded,
                            size: 46,
                            color: Colors.white.withOpacity(0.85),
                          ),
                        ),
                      )
                    else
                      Center(
                        child: Icon(
                          Icons.school_rounded,
                          size: 46,
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              course.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 11,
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
              ),
            ),

            // Details
            Padding(
              padding: const EdgeInsets.all(12),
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
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          course.instructorName ?? 'أستاذ المادة',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        course.price > 0
                            ? '${course.price.toInt()} ${AppStrings.currency}'
                            : AppStrings.free,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      if (course.isPurchased)
                        const MasarBadge(
                          text: 'مشترك',
                          variant: MasarBadgeVariant.success,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          MasarShimmer(width: double.infinity, height: 50, borderRadius: 14),
          SizedBox(height: 18),
          MasarShimmer(width: double.infinity, height: 50, borderRadius: 16),
          SizedBox(height: 22),
          MasarShimmer(width: double.infinity, height: 160, borderRadius: 20),
          SizedBox(height: 26),
          MasarShimmer(width: 140, height: 24, borderRadius: 8),
          SizedBox(height: 14),
          MasarShimmer(width: double.infinity, height: 90, borderRadius: 16),
          SizedBox(height: 26),
          MasarShimmer(width: 160, height: 24, borderRadius: 8),
          SizedBox(height: 14),
          MasarShimmer(width: double.infinity, height: 210, borderRadius: 18),
        ],
      ),
    );
  }
}

class TodayExamCard extends StatefulWidget {
  final TodayExamModel exam;
  final VoidCallback? onExamStart;

  const TodayExamCard({
    super.key,
    required this.exam,
    this.onExamStart,
  });

  @override
  State<TodayExamCard> createState() => _TodayExamCardState();
}

class _TodayExamCardState extends State<TodayExamCard> {
  Timer? _timer;
  late int _secondsLeft;
  late String _status;

  @override
  void initState() {
    super.initState();
    _initTimer();
  }

  void _initTimer() {
    _status = widget.exam.status;
    _secondsLeft = widget.exam.secondsUntilStart;

    if (_status.toLowerCase() == 'upcoming' || _secondsLeft > 0) {
      _startCountdown();
    }
  }

  @override
  void didUpdateWidget(covariant TodayExamCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exam.status != widget.exam.status ||
        oldWidget.exam.secondsUntilStart != widget.exam.secondsUntilStart) {
      _timer?.cancel();
      _initTimer();
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    if (_secondsLeft <= 0) {
      setState(() {
        _status = 'available';
      });
      context.read<HomeCubit>().updateTodayExamStatus('available');
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_secondsLeft > 1) {
          _secondsLeft--;
        } else {
          _secondsLeft = 0;
          _status = 'available';
          timer.cancel();
          context.read<HomeCubit>().updateTodayExamStatus('available');
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final hh = hours.toString().padLeft(2, '0');
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final isAvail = _status.toLowerCase() == 'available' || _secondsLeft == 0;

    return MasarCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 18,
      gradient: isAvail
          ? const LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            )
          : null,
      border: isAvail ? null : Border.all(color: AppColors.border),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.assignment_rounded,
                    color: isAvail ? AppColors.textWhite : AppColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'امتحان اليوم',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color:
                          isAvail ? AppColors.textWhite : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              MasarBadge(
                text: isAvail ? 'متاح الآن' : 'قادم قريباً',
                variant: isAvail
                    ? MasarBadgeVariant.accent
                    : MasarBadgeVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.exam.title,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isAvail ? AppColors.textWhite : AppColors.textPrimary,
            ),
          ),
          if (widget.exam.courseTitle != null &&
              widget.exam.courseTitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              widget.exam.courseTitle!,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                color: isAvail
                    ? AppColors.textWhite.withValues(alpha: 0.8)
                    : AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (!isAvail) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warningSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    color: AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'يبدأ خلال: ${_formatTime(_secondsLeft)}',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.textPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: widget.onExamStart ??
                    () {
                      context.push('/quiz/${widget.exam.id}?is_exam=true');
                    },
                icon: const Icon(Icons.play_circle_fill_rounded),
                label: const Text(
                  'دخول الامتحان',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
