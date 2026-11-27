import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/masar_badge.dart';
import '../../../../core/widgets/masar_button.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import '../../../exams/data/models/exam_model.dart';
import '../../../exams/domain/repositories/exams_repository.dart';
import '../../../../core/utils/lock_reason_helper.dart';
import '../cubit/courses_cubit.dart';
import '../../domain/entities/course.dart';
import '../../data/models/course_model.dart';

class CourseDetailsScreen extends StatefulWidget {
  final int courseId;

  const CourseDetailsScreen({super.key, required this.courseId});

  @override
  State<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends State<CourseDetailsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<CourseDetailsCubit>().loadDetails(widget.courseId);
  }

  void _startLearning(Course course) {
    final courseModel = course is CourseModel ? course : null;

    // 1. If course has currentLesson, start directly with it
    if (courseModel?.currentLesson != null && !courseModel!.currentLesson!.isLocked) {
      context.push('/lessons/${courseModel.currentLesson!.id}');
      return;
    }

    // 2. Otherwise find the first unlocked & uncompleted lesson across sections in order
    if (courseModel != null && courseModel.sections.isNotEmpty) {
      for (final section in courseModel.sections) {
        for (final lesson in section.items) {
          if (!lesson.isCompleted && !lesson.isLocked) {
            context.push('/lessons/${lesson.id}');
            return;
          }
        }
      }
      // If none uncompleted, open the first lesson of the first section
      for (final section in courseModel.sections) {
        if (section.items.isNotEmpty) {
          context.push('/lessons/${section.items.first.id}');
          return;
        }
      }
    }

    // 3. Fallback to course.lessons
    final lessons = courseModel?.lessons;
    if (lessons != null && lessons.isNotEmpty) {
      final targetLesson = lessons.firstWhere(
        (l) => !l.isCompleted && !l.isLocked,
        orElse: () => lessons.first,
      );
      context.push('/lessons/${targetLesson.id}');
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'لا توجد دروس متاحة حالياً في هذا الكورس',
          style: TextStyle(fontFamily: 'Cairo'),
        ),
        backgroundColor: AppColors.info,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onExamTap(ExamModel exam, {required Course course}) async {
    // 1. Subscription check
    if (!course.isPurchased && course.price > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'يجب الاشتراك في الكورس أولاً',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 2. Single attempt after submission
    if (exam.hasSubmittedAttempt ||
        exam.status == 'completed' ||
        exam.scorePercent != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تم تسليم هذا الامتحان مسبقاً',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 3. Rejection before starts_at
    final now = DateTime.now();
    if (exam.isUpcoming ||
        exam.status == 'upcoming' ||
        (exam.startAt != null && now.isBefore(exam.startAt!))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'هذا الامتحان لم يبدأ بعد',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          backgroundColor: AppColors.info,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 4. Rejection after ends_at
    if (exam.isMissed ||
        exam.status == 'missed' ||
        (exam.endAt != null && now.isAfter(exam.endAt!))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'انتهى موعد هذا الامتحان',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      await sl<ExamsRepository>().startExam(exam.id);
    } catch (_) {}
    if (!mounted) return;
    context.push('/quiz/${exam.id}?is_exam=true');
  }

  void _confirmPurchase(Course course) {
    if (course.price <= 0) {
      _startLearning(course);
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) {
        final isFree = course.price <= 0;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            isFree ? 'الاشتراك المجاني' : AppStrings.purchaseConfirmTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isFree
                      ? AppColors.successSurface
                      : AppColors.primarySurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isFree
                      ? Icons.card_giftcard_rounded
                      : Icons.account_balance_wallet_rounded,
                  size: 38,
                  color: isFree ? AppColors.success : AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isFree
                    ? 'هذا الكورس مجاني بالكامل'
                    : 'قيمة الكورس: ${course.price.toInt()} ${AppStrings.currency}',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isFree ? AppColors.success : AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isFree
                    ? 'يمكنك البدء في مشاهدة جميع الدروس فوراً دون أي رسوم.'
                    : AppStrings.purchaseConfirmMsg,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
          actionsPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                    text: isFree ? 'ابدأ التعلم الآن' : 'تأكيد',
                    height: 44,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      if (isFree) {
                        _startLearning(course);
                      } else {
                        context.read<CourseDetailsCubit>().purchaseCourse(
                              course as dynamic,
                            );
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.courseDetails),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: BlocConsumer<CourseDetailsCubit, CourseDetailsState>(
        listener: (context, state) {
          if (state is CourseDetailsPurchased) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  AppStrings.purchaseSuccess,
                  style: TextStyle(fontFamily: 'Cairo'),
                ),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          } else if (state is CourseDetailsError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.message,
                  style: const TextStyle(fontFamily: 'Cairo'),
                ),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is CourseDetailsLoading) {
            return _buildLoading();
          } else if (state is CourseDetailsError && state is! CourseDetailsLoaded) {
            return MasarErrorWidget(
              message: state.message,
              onRetry: () =>
                  context.read<CourseDetailsCubit>().loadDetails(widget.courseId),
            );
          }

          Course? course;
          bool isPurchasing = false;

          if (state is CourseDetailsLoaded) course = state.course;
          if (state is CourseDetailsPurchasing) {
            course = state.course;
            isPurchasing = true;
          }
          if (state is CourseDetailsPurchased) course = state.course;

          if (course == null) return const SizedBox();

          final courseModel = course is CourseModel ? course : null;
          final outcomes = courseModel?.outcomes ?? const <String>[];
          final instructorBio = courseModel?.instructorBio;
          final badge = courseModel?.badge;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Banner / Cover Image
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          height: 190,
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            gradient: AppColors.primaryGradient,
                          ),
                          child: course.thumbnailUrl != null &&
                                  course.thumbnailUrl!.trim().isNotEmpty
                              ? Image.network(
                                  course.thumbnailUrl!.trim(),
                                  height: 190,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Center(
                                    child: Icon(
                                      Icons.school_rounded,
                                      size: 64,
                                      color: Colors.white.withOpacity(0.85),
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Icon(
                                    Icons.school_rounded,
                                    size: 64,
                                    color: Colors.white.withOpacity(0.85),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Title & Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              if (course.categoryName != null)
                                MasarBadge(
                                  text: course.categoryName!,
                                  variant: MasarBadgeVariant.primary,
                                ),
                              if (badge != null && badge.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                MasarBadge(
                                  text: badge,
                                  variant: MasarBadgeVariant.accent,
                                ),
                              ],
                            ],
                          ),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: AppColors.accent,
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                course.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      Text(
                        course.title,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Instructor Card
                      MasarCard(
                        padding: const EdgeInsets.all(12),
                        borderRadius: 14,
                        color: AppColors.surfaceVariant.withOpacity(0.35),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor:
                                  AppColors.primary.withOpacity(0.12),
                              child: const Icon(
                                Icons.person_rounded,
                                color: AppColors.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    course.instructorName ?? 'أستاذ المادة',
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (instructorBio != null &&
                                      instructorBio.isNotEmpty)
                                    Text(
                                      instructorBio,
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Progress Card if enrolled
                      if (course.isPurchased && course.progressPercent > 0) ...[
                        MasarCard(
                          padding: const EdgeInsets.all(14),
                          borderRadius: 14,
                          color: AppColors.primarySurface,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'نسبة إنجازك في الكورس',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                  Text(
                                    '${course.progressPercent.toInt()}%',
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: (course.progressPercent / 100)
                                      .clamp(0.0, 1.0),
                                  backgroundColor: Colors.white,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                          AppColors.primary),
                                  minHeight: 6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      if (course.description != null &&
                          course.description!.isNotEmpty) ...[
                        Text(
                          course.description!,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 14,
                            color: AppColors.textSecondary,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Outcomes section
                      if (outcomes.isNotEmpty) ...[
                        const Text(
                          'ماذا ستتعلم في هذا الكورس؟',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        MasarCard(
                          padding: const EdgeInsets.all(14),
                          borderRadius: 14,
                          child: Column(
                            children: outcomes.map((outcome) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: AppColors.success,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        outcome,
                                        style: const TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 13,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Syllabus Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            AppStrings.syllabus,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (courseModel != null && courseModel.sections.isNotEmpty)
                            Text(
                              '${courseModel.sections.length} أقسام',
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Sections & Curriculum List (Server-ordered)
                      _buildSyllabusSection(courseModel, course),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // Bottom CTA
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                  border: const Border(
                    top: BorderSide(color: AppColors.border),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            AppStrings.price,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            course.price > 0
                                ? '${course.price.toInt()} ${AppStrings.currency}'
                                : AppStrings.free,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: course.price <= 0
                                  ? AppColors.success
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: (course.isPurchased || course.price <= 0)
                            ? MasarButton(
                                text: 'ابدأ التعلم الآن',
                                onPressed: () => _startLearning(course!),
                              )
                            : MasarButton(
                                text: AppStrings.subscribeCourse,
                                isLoading: isPurchasing,
                                onPressed: () => _confirmPurchase(course!),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSyllabusSection(CourseModel? courseModel, Course course) {
    final sections = courseModel?.sections ?? const <CourseSectionModel>[];
    final rootExams = courseModel?.rootExams ?? const <ExamModel>[];

    // If completely empty:
    if (sections.isEmpty && rootExams.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'سيتم إضافة المنهج والدروس قريباً',
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // List of Sections
        ...sections.asMap().entries.map((entry) {
          final sectionIndex = entry.key;
          final section = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildSectionCard(section, sectionIndex, course),
          );
        }),

        // Root Exams (Dated exams without section)
        if (rootExams.isNotEmpty) ...[
          const SizedBox(height: 6),
          _buildRootExamsSection(rootExams, course),
        ],
      ],
    );
  }

  Widget _buildSectionCard(
    CourseSectionModel section,
    int sectionIndex,
    Course course,
  ) {
    final totalItems = section.items.length + section.exams.length;

    return MasarCard(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      border: Border.all(color: AppColors.border.withOpacity(0.8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant.withOpacity(0.35),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: const Border(
                bottom: BorderSide(color: AppColors.border, width: 0.8),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      '${sectionIndex + 1}',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    section.title.trim().isNotEmpty
                        ? section.title
                        : 'القسم ${sectionIndex + 1}',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (section.items.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: MasarBadge(
                      text: '${section.items.length} دروس',
                      variant: MasarBadgeVariant.neutral,
                    ),
                  ),
                if (section.exams.isNotEmpty)
                  MasarBadge(
                    text: '${section.exams.length} امتحان',
                    variant: MasarBadgeVariant.accent,
                  ),
              ],
            ),
          ),

          // Section Content: Lessons then Exams (or empty message)
          if (totalItems == 0)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'لا توجد عناصر في هذه التقسيمة بعد',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // Lessons in server order
                  ...section.items.asMap().entries.map((itemEntry) {
                    final itemIndex = itemEntry.key;
                    final lesson = itemEntry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildLessonRow(
                        lesson: lesson,
                        sectionIndex: sectionIndex,
                        itemIndex: itemIndex,
                        course: course,
                      ),
                    );
                  }),

                  // Exams in server order
                  ...section.exams.map((exam) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildExamRow(exam, course: course),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLessonRow({
    required LessonModel lesson,
    required int sectionIndex,
    required int itemIndex,
    required Course course,
  }) {
    bool isLocked = lesson.isLocked || lesson.contentLocked;
    if (!course.isPurchased && course.price > 0 && !lesson.isPreview) {
      if (sectionIndex > 0 || itemIndex > 0) {
        isLocked = true;
      }
    }

    final bool isCompleted;
    if (lesson.isQuizKind) {
      if (course.mustPassQuiz) {
        isCompleted = lesson.isQuizPassed;
      } else {
        isCompleted =
            lesson.isQuizAnswered || lesson.isCompleted || lesson.isQuizPassed;
      }
    } else {
      isCompleted = lesson.isCompleted;
    }

    final String lockMessage = lesson.videoMessage ??
        LockReasonHelper.getReasonArabicMessage(
          lesson.lockReason,
          defaultMessage: AppStrings.lessonLocked,
        );

    final IconData leadingIcon;
    if (isLocked) {
      leadingIcon = Icons.lock_rounded;
    } else if (isCompleted) {
      leadingIcon = Icons.check_circle_rounded;
    } else if (lesson.isQuizKind) {
      leadingIcon = Icons.quiz_rounded;
    } else {
      leadingIcon = Icons.play_arrow_rounded;
    }

    return InkWell(
      onTap: isLocked
          ? () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    lockMessage,
                    style: const TextStyle(fontFamily: 'Cairo'),
                  ),
                  backgroundColor: AppColors.warning,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          : () => context.push('/lessons/${lesson.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isCompleted
              ? AppColors.successSurface.withOpacity(0.5)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isCompleted
                ? AppColors.success.withOpacity(0.3)
                : AppColors.border.withOpacity(0.6),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isLocked
                    ? AppColors.surfaceVariant
                    : (isCompleted
                        ? AppColors.successSurface
                        : (lesson.isQuizKind
                            ? AppColors.accentSurface
                            : AppColors.primarySurface)),
                shape: BoxShape.circle,
              ),
              child: Icon(
                leadingIcon,
                color: isLocked
                    ? AppColors.textTertiary
                    : (isCompleted
                        ? AppColors.success
                        : (lesson.isQuizKind
                            ? AppColors.accent
                            : AppColors.primary)),
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isLocked
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (lesson.durationMinutes > 0 && lesson.isVideoKind)
                    Text(
                      '${lesson.durationMinutes} دقيقة',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                ],
              ),
            ),
            if (lesson.isPreview)
              const Padding(
                padding: EdgeInsets.only(left: 6),
                child: MasarBadge(
                  text: 'معاينة مجانية',
                  variant: MasarBadgeVariant.success,
                ),
              ),
            if (lesson.isQuizKind)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: MasarBadge(
                  text: isCompleted
                      ? (lesson.isQuizPassed ? 'ناجح' : 'تم التسليم')
                      : 'امتحان',
                  variant: isCompleted
                      ? (lesson.isQuizPassed
                          ? MasarBadgeVariant.success
                          : MasarBadgeVariant.warning)
                      : MasarBadgeVariant.accent,
                ),
              )
            else if (lesson.hasQuiz == true)
              const MasarBadge(
                text: 'اختبار',
                variant: MasarBadgeVariant.accent,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildExamRow(ExamModel exam, {required Course course}) {
    return InkWell(
      onTap: () => _onExamTap(exam, course: course),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.accentSurface.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.accent.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.accentSurface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
              ),
              child: const Icon(
                Icons.assignment_outlined,
                color: AppColors.accentDark,
                size: 17,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exam.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Row(
                    children: [
                      if (exam.durationMinutes > 0) ...[
                        Text(
                          '${exam.durationMinutes} دقيقة',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (exam.questionsCount > 0)
                        Text(
                          '${exam.questionsCount} سؤال',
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
            if (exam.hasSubmittedAttempt ||
                exam.status == 'completed' ||
                exam.scorePercent != null)
              MasarBadge(
                text: exam.scorePercent != null
                    ? '${exam.scorePercent!.toInt()}%'
                    : 'مكتمل',
                variant: MasarBadgeVariant.success,
              )
            else if (exam.isUpcoming || exam.status == 'upcoming')
              const MasarBadge(
                text: 'قادم',
                variant: MasarBadgeVariant.neutral,
              )
            else if (exam.isMissed || exam.status == 'missed')
              const MasarBadge(
                text: 'فائت',
                variant: MasarBadgeVariant.error,
              )
            else
              const MasarBadge(
                text: 'امتحان',
                variant: MasarBadgeVariant.accent,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRootExamsSection(List<ExamModel> exams, Course course) {
    return MasarCard(
      padding: EdgeInsets.zero,
      borderRadius: 16,
      border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant.withValues(alpha: 0.35),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: const Border(
                bottom: BorderSide(color: AppColors.border, width: 0.8),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.assignment_late_outlined,
                  color: AppColors.accentDark,
                  size: 20,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'الامتحانات العامة للمقرر',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                MasarBadge(
                  text: '${exams.length} امتحان',
                  variant: MasarBadgeVariant.accent,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: exams.map((exam) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildExamRow(exam, course: course),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: const [
          MasarShimmer(width: double.infinity, height: 180, borderRadius: 20),
          SizedBox(height: 20),
          MasarShimmer(width: double.infinity, height: 30, borderRadius: 10),
          SizedBox(height: 12),
          MasarShimmer(width: 150, height: 20, borderRadius: 8),
          SizedBox(height: 24),
          MasarShimmer(width: double.infinity, height: 60, borderRadius: 14),
          SizedBox(height: 12),
          MasarShimmer(width: double.infinity, height: 60, borderRadius: 14),
        ],
      ),
    );
  }
}
