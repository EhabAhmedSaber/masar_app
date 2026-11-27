import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/html_math_text.dart';
import '../../../../core/widgets/masar_badge.dart';
import '../../../../core/widgets/masar_button.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_empty_widget.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import '../../../../core/animations/fade_slide_transition.dart';
import '../../../../core/animations/scale_tap.dart';
import '../cubit/quiz_cubit.dart';
import '../../data/models/quiz_model.dart';

class QuizScreen extends StatefulWidget {
  final int lessonId;
  final bool isExam;

  const QuizScreen({
    super.key,
    required this.lessonId,
    this.isExam = false,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  @override
  void initState() {
    super.initState();
    _startQuizSession();
  }

  void _startQuizSession() {
    if (widget.isExam) {
      context.read<QuizCubit>().startExam(widget.lessonId);
    } else {
      context.read<QuizCubit>().startLessonQuiz(widget.lessonId);
    }
  }

  void _confirmSubmit() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          AppStrings.submitQuiz,
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
        ),
        content: const Text(
          AppStrings.submitQuizConfirm,
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: 'Cairo', fontSize: 13),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MasarButton(
                  text: 'تسليم',
                  height: 42,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.read<QuizCubit>().submitQuiz();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.isExam ? 'الامتحان' : AppStrings.takeQuiz),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: BlocBuilder<QuizCubit, QuizState>(
        builder: (context, state) {
          if (state is QuizLoading || state is QuizSubmitting) {
            return _buildLoading(isSubmitting: state is QuizSubmitting);
          } else if (state is QuizError) {
            return MasarErrorWidget(
              message: state.message,
              onRetry: _startQuizSession,
            );
          } else if (state is QuizSubmitted) {
            return _buildResultView(state.result);
          } else if (state is QuizActive) {
            return _buildQuizActive(state);
          }
          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildQuizActive(QuizActive state) {
    final questions = state.quiz.questions;
    if (questions.isEmpty) {
      return MasarEmptyWidget(
        title: 'لا توجد أسئلة متاحة',
        subtitle: 'سيتم إضافة أسئلة هذا الاختبار قريباً',
        actionText: widget.isExam ? 'العودة' : 'العودة للدرس',
        onAction: () => context.pop(),
      );
    }

    final currentIndex = state.currentQuestionIndex;
    final currentQuestion = questions[currentIndex];
    final progress = (currentIndex + 1) / questions.length;

    String typeLabel = 'اختيار من متعدد';
    if (currentQuestion.isTrueFalse) {
      typeLabel = 'صح أم خطأ';
    } else if (currentQuestion.isFillBlanks) {
      typeLabel = 'املأ الفراغات';
    }

    return Column(
      children: [
        // Top Stepper Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        'السؤال ${currentIndex + 1} من ${questions.length}',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      MasarBadge(
                        text: typeLabel,
                        variant: MasarBadgeVariant.neutral,
                      ),
                    ],
                  ),
                  MasarBadge(
                    text: '${currentQuestion.points} درجات',
                    variant: MasarBadgeVariant.accent,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  tween: Tween<double>(begin: 0.0, end: progress),
                  builder: (context, val, _) {
                    return LinearProgressIndicator(
                      value: val,
                      backgroundColor: AppColors.surfaceVariant,
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(AppColors.primary),
                      minHeight: 6,
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // Question & Choices Content
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.04, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: SingleChildScrollView(
              key: ValueKey<int>(currentQuestion.id),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Question Card (Optional Image + HTML Math Text Body)
                  _buildQuestionCard(currentQuestion),

                  const SizedBox(height: 20),

                  // 2. Answer Area by Question Type
                  if (currentQuestion.isTrueFalse)
                    _buildTrueFalseArea(currentQuestion, state)
                  else if (currentQuestion.isFillBlanks)
                    _buildFillBlanksArea(currentQuestion, state)
                  else
                    _buildMcqArea(currentQuestion, state),
                ],
              ),
            ),
          ),
        ),

        // Navigation CTA Bottom Bar
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                if (currentIndex > 0) ...[
                  Expanded(
                    child: MasarButton(
                      text: 'السابق',
                      variant: MasarButtonVariant.outlined,
                      height: 46,
                      onPressed: () {
                        context
                            .read<QuizCubit>()
                            .goToQuestion(currentIndex - 1);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: MasarButton(
                    text: currentIndex == questions.length - 1
                        ? AppStrings.submitQuiz
                        : 'التالي',
                    height: 46,
                    onPressed: () {
                      if (currentIndex < questions.length - 1) {
                        context
                            .read<QuizCubit>()
                            .goToQuestion(currentIndex + 1);
                      } else {
                        _confirmSubmit();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // Question Card (Image + HTML & Math)
  // ==========================================

  Widget _buildQuestionCard(QuestionModel question) {
    return MasarCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Optional Question Image
          if (question.hasImage) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 220),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.network(
                  question.imageUrl!,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const SizedBox(
                      height: 180,
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 100,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      size: 40,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Question Body Text with HTML, Fractions & Powers
          HtmlMathText(
            html: question.body,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MCQ Answer Area (Multi-Select Supported)
  // ==========================================

  Widget _buildMcqArea(QuestionModel question, QuizActive state) {
    final selectedSet =
        state.selectedChoices[question.id] ?? <int>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'اختر الإجابة أو الإجابات الصحيحة:',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: question.choices.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final choice = question.choices[index];
            final isSelected = selectedSet.contains(choice.id);

            return ScaleTap(
              onTap: () {
                context.read<QuizCubit>().toggleChoice(question.id, choice.id);
              },
              child: MasarCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                borderRadius: 14,
                color: isSelected
                    ? AppColors.primarySurface
                    : AppColors.surface,
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                  width: isSelected ? 1.8 : 1,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Multi-select Checkbox Indicator
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textTertiary,
                          width: 2,
                        ),
                        color: isSelected
                            ? AppColors.primary
                            : Colors.transparent,
                      ),
                      child: Center(
                        child: AnimatedScale(
                          scale: isSelected ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.elasticOut,
                          child: const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: AppColors.textWhite,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Choice Content (Image, Text, or Both)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (choice.hasImage) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                constraints: const BoxConstraints(maxHeight: 120),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant
                                      .withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Image.network(
                                  choice.imageUrl!,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Padding(
                                    padding: EdgeInsets.all(8.0),
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      size: 30,
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (choice.hasText) const SizedBox(height: 8),
                          ],
                          if (choice.hasText)
                            HtmlMathText(
                              html: choice.body,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? AppColors.primaryDark
                                    : AppColors.textPrimary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ==========================================
  // True / False Answer Area (Two Large Buttons)
  // ==========================================

  Widget _buildTrueFalseArea(QuestionModel question, QuizActive state) {
    final selectedSet =
        state.selectedChoices[question.id] ?? <int>{};

    ChoiceModel? trueChoice;
    ChoiceModel? falseChoice;

    for (final c in question.choices) {
      final clean = c.body
          .replaceAll(RegExp(r'<[^>]*>'), '')
          .trim()
          .toLowerCase();
      if (clean.contains('صح') ||
          clean.contains('صواب') ||
          clean == 'true' ||
          clean == '1') {
        trueChoice = c;
      } else if (clean.contains('خطأ') ||
          clean.contains('خطا') ||
          clean == 'false' ||
          clean == '0') {
        falseChoice = c;
      }
    }

    if (trueChoice == null && question.choices.isNotEmpty) {
      trueChoice = question.choices[0];
    }
    if (falseChoice == null && question.choices.length > 1) {
      falseChoice = question.choices[1];
    }

    final isTrueSelected =
        trueChoice != null && selectedSet.contains(trueChoice.id);
    final isFalseSelected =
        falseChoice != null && selectedSet.contains(falseChoice.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'حدد ما إذا كانت العبارة صحيحة أم خاطئة:',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            // Button 1: True / صح
            Expanded(
              child: ScaleTap(
                onTap: () {
                  if (trueChoice != null) {
                    context
                        .read<QuizCubit>()
                        .selectTrueFalse(question.id, trueChoice.id);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: isTrueSelected
                        ? AppColors.successSurface
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isTrueSelected
                          ? AppColors.success
                          : AppColors.border,
                      width: isTrueSelected ? 2.0 : 1.2,
                    ),
                    boxShadow: isTrueSelected
                        ? [
                            BoxShadow(
                              color: AppColors.success.withValues(alpha: 0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 36,
                        color: isTrueSelected
                            ? AppColors.success
                            : AppColors.textTertiary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'صح',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isTrueSelected
                              ? AppColors.success
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(width: 14),

            // Button 2: False / خطأ
            Expanded(
              child: ScaleTap(
                onTap: () {
                  if (falseChoice != null) {
                    context
                        .read<QuizCubit>()
                        .selectTrueFalse(question.id, falseChoice.id);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: isFalseSelected
                        ? AppColors.errorSurface
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isFalseSelected
                          ? AppColors.error
                          : AppColors.border,
                      width: isFalseSelected ? 2.0 : 1.2,
                    ),
                    boxShadow: isFalseSelected
                        ? [
                            BoxShadow(
                              color: AppColors.error.withValues(alpha: 0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cancel_rounded,
                        size: 36,
                        color: isFalseSelected
                            ? AppColors.error
                            : AppColors.textTertiary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'خطأ',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isFalseSelected
                              ? AppColors.error
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // Fill in the Blanks Answer Area
  // ==========================================

  Widget _buildFillBlanksArea(QuestionModel question, QuizActive state) {
    final count = question.blanksCount > 0 ? question.blanksCount : 1;
    final savedBlanks = state.blankAnswers[question.id] ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'املأ الفراغات التالية بالإجابة المناسبة:',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: count,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            final initialVal =
                index < savedBlanks.length ? savedBlanks[index] : '';

            return MasarCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              borderRadius: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.edit_note_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'الفراغ رقم ${index + 1}',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: initialVal,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'اكتب إجابة الفراغ ${index + 1} هنا...',
                      hintStyle: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        color: AppColors.textTertiary,
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceVariant.withValues(alpha: 0.35),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onChanged: (val) {
                      context
                          .read<QuizCubit>()
                          .setBlankAnswer(question.id, index, val);
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // ==========================================
  // Result View
  // ==========================================

  Widget _buildResultView(QuizResultModel result) {
    final passed = result.isPassed;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 28.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            tween: Tween<double>(begin: 0.0, end: 1.0),
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: child,
              );
            },
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: passed ? AppColors.successSurface : AppColors.errorSurface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (passed ? AppColors.success : AppColors.error)
                        .withValues(alpha: 0.2),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                passed ? Icons.emoji_events_rounded : Icons.replay_rounded,
                size: 52,
                color: passed ? AppColors.success : AppColors.error,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            passed ? AppStrings.passed : AppStrings.failed,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          if (result.message != null && result.message!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              result.message!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 14),
          MasarCard(
            borderRadius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Text(
                      'النسبة المئوية',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 1000),
                      curve: Curves.easeOutCubic,
                      tween: Tween<double>(begin: 0, end: result.percentage),
                      builder: (context, val, _) {
                        return Text(
                          '${val.toInt()}%',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: passed ? AppColors.success : AppColors.error,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                Container(width: 1, height: 36, color: AppColors.border),
                Column(
                  children: [
                    const Text(
                      'إجابات صحيحة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    Text(
                      '${result.correctCount}',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
                Container(width: 1, height: 36, color: AppColors.border),
                Column(
                  children: [
                    const Text(
                      'إجابات خاطئة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    Text(
                      '${result.wrongCount}',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (result.reviews.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Align(
              alignment: Alignment.centerRight,
              child: Text(
                'مراجعة الأسئلة والإجابات',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: result.reviews.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final rev = result.reviews[index];
                final isRight = rev.isCorrect;
                return FadeSlideTransition(
                  delay: Duration(milliseconds: (index * 60).clamp(0, 600)),
                  duration: const Duration(milliseconds: 300),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isRight
                          ? AppColors.successSurface
                          : AppColors.errorSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isRight
                            ? AppColors.success.withValues(alpha: 0.3)
                            : AppColors.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isRight
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color: isRight ? AppColors.success : AppColors.error,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: HtmlMathText(
                            html: rev.question.isNotEmpty
                                ? rev.question
                                : 'السؤال رقم ${index + 1}',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isRight
                                  ? AppColors.textPrimary
                                  : AppColors.error,
                            ),
                          ),
                        ),
                        MasarBadge(
                          text: isRight ? 'صحيحة' : 'خاطئة',
                          variant: isRight
                              ? MasarBadgeVariant.success
                              : MasarBadgeVariant.error,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 24),
          if (!passed) ...[
            MasarButton(
              text: 'كراسة الغلطات',
              icon: Icons.auto_stories_rounded,
              variant: MasarButtonVariant.secondary,
              height: 48,
              onPressed: () => context.push('/margin'),
            ),
            const SizedBox(height: 12),
          ],
          if (result.nextLesson != null) ...[
            MasarButton(
              text: result.nextLesson!.isQuiz
                  ? 'الامتحان التالي: ${result.nextLesson!.title}'
                  : 'الدرس التالي: ${result.nextLesson!.title}',
              icon: result.nextLesson!.isQuiz
                  ? Icons.quiz_rounded
                  : Icons.play_circle_filled_rounded,
              height: 48,
              onPressed: () {
                context.pushReplacement('/lessons/${result.nextLesson!.id}');
              },
            ),
            const SizedBox(height: 12),
          ],
          MasarButton(
            text: widget.isExam ? 'العودة للامتحانات' : 'العودة للدرس',
            height: 48,
            variant: result.nextLesson != null
                ? MasarButtonVariant.outlined
                : MasarButtonVariant.primary,
            onPressed: () => context.pop(),
          ),
          const SizedBox(height: 12),
          MasarButton(
            text: 'إعادة المحاولة',
            variant: MasarButtonVariant.outlined,
            height: 48,
            onPressed: _startQuizSession,
          ),
        ],
      ),
    );
  }

  Widget _buildLoading({bool isSubmitting = false}) {
    if (isSubmitting) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: 16),
            Text(
              'جاري تسليم الإجابات...',
              style: TextStyle(
                fontFamily: 'Cairo',
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: const [
          MasarShimmer(width: double.infinity, height: 20, borderRadius: 6),
          SizedBox(height: 20),
          MasarShimmer(width: double.infinity, height: 100, borderRadius: 16),
          SizedBox(height: 20),
          MasarShimmer(width: double.infinity, height: 50, borderRadius: 14),
          SizedBox(height: 12),
          MasarShimmer(width: double.infinity, height: 50, borderRadius: 14),
          SizedBox(height: 12),
          MasarShimmer(width: double.infinity, height: 50, borderRadius: 14),
        ],
      ),
    );
  }
}
