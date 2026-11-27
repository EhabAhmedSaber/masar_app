import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../../features/courses/data/models/course_model.dart';

class MasarFilterBottomSheet extends StatefulWidget {
  final List<CategoryModel> categories;
  final int? initialCategoryId;
  final bool initialIsFreeOnly;
  final int? initialGradeLevelId;
  final void Function({
    int? categoryId,
    bool isFreeOnly,
    int? gradeLevelId,
  }) onApply;

  const MasarFilterBottomSheet({
    super.key,
    required this.categories,
    this.initialCategoryId,
    this.initialIsFreeOnly = false,
    this.initialGradeLevelId,
    required this.onApply,
  });

  static Future<void> show(
    BuildContext context, {
    required List<CategoryModel> categories,
    int? initialCategoryId,
    bool initialIsFreeOnly = false,
    int? initialGradeLevelId,
    required void Function({
      int? categoryId,
      bool isFreeOnly,
      int? gradeLevelId,
    }) onApply,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MasarFilterBottomSheet(
        categories: categories,
        initialCategoryId: initialCategoryId,
        initialIsFreeOnly: initialIsFreeOnly,
        initialGradeLevelId: initialGradeLevelId,
        onApply: onApply,
      ),
    );
  }

  @override
  State<MasarFilterBottomSheet> createState() => _MasarFilterBottomSheetState();
}

class _MasarFilterBottomSheetState extends State<MasarFilterBottomSheet> {
  int? _selectedCategoryId;
  bool _isFreeOnly = false;
  int? _selectedGradeLevelId;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
    _isFreeOnly = widget.initialIsFreeOnly;
    _selectedGradeLevelId = widget.initialGradeLevelId;
  }

  void _reset() {
    setState(() {
      _selectedCategoryId = null;
      _isFreeOnly = false;
      _selectedGradeLevelId = null;
    });
  }

  void _apply() {
    Navigator.of(context).pop();
    widget.onApply(
      categoryId: _selectedCategoryId,
      isFreeOnly: _isFreeOnly,
      gradeLevelId: _selectedGradeLevelId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(Icons.tune_rounded, color: AppColors.primary, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'تصفية الكورسات',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: _reset,
                  child: const Text(
                    'إعادة ضبط',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // 1. Categories / Subjects
            if (widget.categories.isNotEmpty) ...[
              const Text(
                'المادة / القسم',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFilterChip(
                    label: 'الكل',
                    isSelected: _selectedCategoryId == null,
                    onTap: () {
                      setState(() {
                        _selectedCategoryId = null;
                      });
                    },
                  ),
                  ...widget.categories.map((cat) {
                    final selected = _selectedCategoryId == cat.id;
                    return _buildFilterChip(
                      label: cat.name,
                      icon: cat.icon,
                      isSelected: selected,
                      onTap: () {
                        setState(() {
                          _selectedCategoryId = selected ? null : cat.id;
                        });
                      },
                    );
                  }),
                ],
              ),
              const SizedBox(height: 20),
            ],

            // 2. Pricing Type
            const Text(
              'نوع السعر',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildOptionTile(
                    title: 'جميع الكورسات',
                    subtitle: 'مدفوع ومجاني',
                    isSelected: !_isFreeOnly,
                    icon: Icons.all_inclusive_rounded,
                    onTap: () {
                      setState(() {
                        _isFreeOnly = false;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildOptionTile(
                    title: 'الكورسات المجانية',
                    subtitle: 'مجاناً 100%',
                    isSelected: _isFreeOnly,
                    icon: Icons.card_giftcard_rounded,
                    activeColor: AppColors.success,
                    onTap: () {
                      setState(() {
                        _isFreeOnly = true;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 3. Grade Level
            const Text(
              'الصف الدراسي',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildFilterChip(
                  label: 'جميع الصفوف',
                  isSelected: _selectedGradeLevelId == null,
                  onTap: () {
                    setState(() {
                      _selectedGradeLevelId = null;
                    });
                  },
                ),
                _buildFilterChip(
                  label: 'الصف الأول الثانوي',
                  isSelected: _selectedGradeLevelId == 101,
                  onTap: () {
                    setState(() {
                      _selectedGradeLevelId =
                          _selectedGradeLevelId == 101 ? null : 101;
                    });
                  },
                ),
                _buildFilterChip(
                  label: 'الصف الثاني الثانوي',
                  isSelected: _selectedGradeLevelId == 102,
                  onTap: () {
                    setState(() {
                      _selectedGradeLevelId =
                          _selectedGradeLevelId == 102 ? null : 102;
                    });
                  },
                ),
                _buildFilterChip(
                  label: 'الصف الثالث الثانوي',
                  isSelected: _selectedGradeLevelId == 1,
                  onTap: () {
                    setState(() {
                      _selectedGradeLevelId =
                          _selectedGradeLevelId == 1 ? null : 1;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Action Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textWhite,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              onPressed: _apply,
              child: const Text(
                'تطبيق الفلتر',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    String? icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primarySurface : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null && icon.isNotEmpty) ...[
              Text(
                icon,
                style: TextStyle(
                  fontSize: 12,
                  color: isSelected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required String title,
    required String subtitle,
    required bool isSelected,
    required IconData icon,
    Color activeColor = AppColors.primary,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.08)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? activeColor : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? activeColor : AppColors.textTertiary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? activeColor : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
