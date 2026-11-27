import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/html_math_text.dart';
import '../../../../core/widgets/masar_badge.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_empty_widget.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import '../../../../core/animations/scale_tap.dart';
import '../cubit/margin_cubit.dart';
import '../../data/models/margin_model.dart';

class MarginScreen extends StatefulWidget {
  const MarginScreen({super.key});

  @override
  State<MarginScreen> createState() => _MarginScreenState();
}

class _MarginScreenState extends State<MarginScreen> {
  @override
  void initState() {
    super.initState();
    context.read<MarginCubit>().loadMargin();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('كراسة الغلطات (هامش الغلط)'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => context.read<MarginCubit>().loadMargin(),
          child: BlocBuilder<MarginCubit, MarginState>(
            builder: (context, state) {
              if (state is MarginLoading) {
                return _buildLoading();
              } else if (state is MarginError) {
                return MasarErrorWidget(
                  message: state.message,
                  onRetry: () => context.read<MarginCubit>().loadMargin(),
                );
              } else if (state is MarginLoaded) {
                return _buildContent(state.marginData);
              }
              return const SizedBox();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(MarginDataModel data) {
    if (data.count == 0 || data.items.isEmpty) {
      return MasarEmptyWidget(
        title: 'مفيش غلطات مفتوحة',
        subtitle: 'رائع جداً! لا توجد أي أخطاء مفتوحة تحتاج لمراجعتها الآن.',
        actionText: 'العودة للرئيسية',
        onAction: () => context.pop(),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      itemCount: data.items.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildHeader(data.count);
        }
        final item = data.items[index - 1];
        return _buildMistakeCard(item);
      },
    );
  }

  Widget _buildHeader(int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(
                Icons.menu_book_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'الأسئلة التي تحتاج مراجعة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          MasarBadge(
            text: '$count سؤال',
            variant: MasarBadgeVariant.accent,
          ),
        ],
      ),
    );
  }

  Widget _buildMistakeCard(MarginItemModel item) {
    return ScaleTap(
      onTap: () {
        if (item.lessonId > 0) {
          context.push('/lessons/${item.lessonId}');
        }
      },
      child: MasarCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Lesson & Quiz header
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.play_lesson_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.lessonTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (item.courseTitle != null && item.courseTitle!.isNotEmpty)
                  MasarBadge(
                    text: item.courseTitle!,
                    variant: MasarBadgeVariant.neutral,
                    fontSize: 10,
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // Optional Question Image
            if (item.hasImage) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 180),
                  color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                  child: Image.network(
                    item.imageUrl!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.textTertiary,
                        size: 32,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],

            // Question Text (with HTML and Math Fractions / Powers)
            HtmlMathText(
              html: item.question,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 14),

            // User Answer Pill (if present)
            if (item.yourAnswer != null && item.yourAnswer!.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.errorSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.cancel_rounded,
                      size: 16,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          children: [
                            const TextSpan(
                              text: 'إجابتك السابقة: ',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.error,
                              ),
                            ),
                            TextSpan(
                              text: item.yourAnswer!,
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Correct Answer Pill (if present)
            if (item.correctAnswer != null &&
                item.correctAnswer!.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.successSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          children: [
                            const TextSpan(
                              text: 'الإجابة الصحيحة: ',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.success,
                              ),
                            ),
                            TextSpan(
                              text: item.correctAnswer!,
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Bottom action: Tap to open lesson
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: const [
                Text(
                  'انتقل لشرح الحصة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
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
          ],
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: const [
          MasarShimmer(width: double.infinity, height: 30, borderRadius: 8),
          SizedBox(height: 16),
          MasarShimmer(width: double.infinity, height: 140, borderRadius: 16),
          SizedBox(height: 14),
          MasarShimmer(width: double.infinity, height: 140, borderRadius: 16),
          SizedBox(height: 14),
          MasarShimmer(width: double.infinity, height: 140, borderRadius: 16),
        ],
      ),
    );
  }
}
