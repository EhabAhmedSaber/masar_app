import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/masar_badge.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_empty_widget.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_filter_bottom_sheet.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import '../../../../core/animations/scale_tap.dart';
import '../../../home/domain/repositories/home_repository.dart';
import '../cubit/courses_cubit.dart';
import '../../data/models/course_model.dart';

class CoursesScreen extends StatefulWidget {
  final String? initialQuery;
  final int? initialCategoryId;
  final bool initialIsFreeOnly;
  final int? initialGradeLevelId;

  const CoursesScreen({
    super.key,
    this.initialQuery,
    this.initialCategoryId,
    this.initialIsFreeOnly = false,
    this.initialGradeLevelId,
  });

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final TextEditingController _searchController = TextEditingController();
  int? _selectedCategory;
  bool _isFreeOnly = false;
  int? _selectedGradeLevel;
  List<CategoryModel> _categories = [];
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery ?? '';
    _selectedCategory = widget.initialCategoryId;
    _isFreeOnly = widget.initialIsFreeOnly;
    _selectedGradeLevel = widget.initialGradeLevelId;
    _fetch();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await sl<HomeRepository>().getCategories();
      if (mounted) {
        setState(() {
          _categories = cats;
          _isLoadingCategories = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingCategories = false;
        });
      }
    }
  }

  void _fetch() {
    context.read<CoursesCubit>().fetchCourses(
          query: _searchController.text.trim().isEmpty
              ? null
              : _searchController.text.trim(),
          categoryId: _selectedCategory,
          gradeLevelId: _selectedGradeLevel,
          isFreeOnly: _isFreeOnly,
        );
  }

  bool get _hasActiveFilters =>
      _isFreeOnly || _selectedCategory != null || _selectedGradeLevel != null;

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _selectedCategory = null;
      _isFreeOnly = false;
      _selectedGradeLevel = null;
    });
    _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('دليل الكورسات'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (_hasActiveFilters)
            TextButton.icon(
              onPressed: _resetFilters,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text(
                'إعادة تعيين',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 12),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onSubmitted: (_) => _fetch(),
                    decoration: InputDecoration(
                      hintText: AppStrings.searchPlaceholder,
                      hintStyle: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        color: AppColors.textTertiary,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.primary,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 20),
                              onPressed: () {
                                _searchController.clear();
                                _fetch();
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ScaleTap(
                  onTap: () {
                    MasarFilterBottomSheet.show(
                      context,
                      categories: _categories,
                      initialCategoryId: _selectedCategory,
                      initialIsFreeOnly: _isFreeOnly,
                      initialGradeLevelId: _selectedGradeLevel,
                      onApply: ({categoryId, isFreeOnly = false, gradeLevelId}) {
                        setState(() {
                          _selectedCategory = categoryId;
                          _isFreeOnly = isFreeOnly;
                          _selectedGradeLevel = gradeLevelId;
                        });
                        _fetch();
                      },
                    );
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          color: _hasActiveFilters
                              ? AppColors.primary
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hasActiveFilters
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Icon(
                          Icons.tune_rounded,
                          color: _hasActiveFilters
                              ? AppColors.textWhite
                              : AppColors.primary,
                          size: 22,
                        ),
                      ),
                      if (_hasActiveFilters)
                        Positioned(
                          top: -3,
                          right: -3,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Horizontal Quick Category / Free Chips
          if (!_isLoadingCategories && _categories.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                children: [
                  // "All" chip
                  _buildQuickChip(
                    label: 'الكل',
                    isSelected: _selectedCategory == null && !_isFreeOnly,
                    onTap: () {
                      setState(() {
                        _selectedCategory = null;
                        _isFreeOnly = false;
                      });
                      _fetch();
                    },
                  ),
                  const SizedBox(width: 8),

                  // "Free Courses" chip
                  _buildQuickChip(
                    label: '🎁 الكورسات المجانية',
                    isSelected: _isFreeOnly,
                    activeColor: AppColors.success,
                    onTap: () {
                      setState(() {
                        _isFreeOnly = !_isFreeOnly;
                      });
                      _fetch();
                    },
                  ),
                  const SizedBox(width: 8),

                  // Each category
                  ..._categories.map((cat) {
                    final selected = _selectedCategory == cat.id;
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _buildQuickChip(
                        label: '${cat.icon ?? ''} ${cat.name}'.trim(),
                        isSelected: selected,
                        onTap: () {
                          setState(() {
                            _selectedCategory = selected ? null : cat.id;
                          });
                          _fetch();
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          const SizedBox(height: 6),

          // Course List View
          Expanded(
            child: BlocBuilder<CoursesCubit, CoursesState>(
              builder: (context, state) {
                if (state is CoursesLoading) {
                  return _buildLoading();
                } else if (state is CoursesError) {
                  return MasarErrorWidget(
                    message: state.message,
                    onRetry: _fetch,
                  );
                } else if (state is CoursesLoaded) {
                  if (state.courses.isEmpty) {
                    return MasarEmptyWidget(
                      title: _isFreeOnly
                          ? 'لا توجد كورسات مجانية حالياً'
                          : 'لا توجد نتائج مطابقة',
                      subtitle: _isFreeOnly
                          ? 'جميع الكورسات المعروضة حالياً باشتراك رمزي، يمكنك تصفح باقي الكورسات'
                          : 'جرب البحث بكلمات أخرى أو اختر قسماً مختلفاً',
                      actionText: 'عرض جميع الكورسات',
                      onAction: _resetFilters,
                    );
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.all(18),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.74,
                    ),
                    itemCount: state.courses.length,
                    itemBuilder: (context, index) {
                      final course = state.courses[index];
                      return MasarCard(
                        onTap: () {
                          if (course.id > 0) {
                            context.push('/courses/${course.id}');
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('بيانات الكورس غير متوفرة'),
                              ),
                            );
                          }
                        },
                        padding: EdgeInsets.zero,
                        borderRadius: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(16),
                              ),
                              child: Container(
                                height: 100,
                                width: double.infinity,
                                decoration: const BoxDecoration(
                                  gradient: AppColors.primaryGradient,
                                ),
                                child: course.thumbnailUrl != null &&
                                        course.thumbnailUrl!.trim().isNotEmpty
                                    ? Image.network(
                                        course.thumbnailUrl!.trim(),
                                        height: 100,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Center(
                                          child: Icon(
                                            Icons.menu_book_rounded,
                                            size: 40,
                                            color: Colors.white,
                                          ),
                                        ),
                                      )
                                    : const Center(
                                        child: Icon(
                                          Icons.menu_book_rounded,
                                          size: 40,
                                          color: Colors.white,
                                        ),
                                      ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    course.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    course.instructorName ?? 'أستاذ المادة',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        course.price > 0
                                            ? '${course.price.toInt()} ${AppStrings.currency}'
                                            : AppStrings.free,
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: course.price <= 0
                                              ? AppColors.success
                                              : AppColors.primary,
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

  Widget _buildQuickChip({
    required String label,
    required bool isSelected,
    Color activeColor = AppColors.primary,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.12)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? activeColor : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              color: isSelected ? activeColor : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return GridView.builder(
      padding: const EdgeInsets.all(18),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.74,
      ),
      itemCount: 6,
      itemBuilder: (_, _) => const MasarShimmer(
        width: double.infinity,
        height: 180,
        borderRadius: 16,
      ),
    );
  }
}
