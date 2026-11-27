import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum MasarBadgeVariant { primary, accent, success, warning, error, neutral }

class MasarBadge extends StatelessWidget {
  final String text;
  final IconData? icon;
  final MasarBadgeVariant variant;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const MasarBadge({
    super.key,
    required this.text,
    this.icon,
    this.variant = MasarBadgeVariant.primary,
    this.fontSize = 11,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    switch (variant) {
      case MasarBadgeVariant.primary:
        bg = AppColors.primarySurface;
        fg = AppColors.primary;
        break;
      case MasarBadgeVariant.accent:
        bg = AppColors.accentLight;
        fg = AppColors.accentDark;
        break;
      case MasarBadgeVariant.success:
        bg = AppColors.successSurface;
        fg = AppColors.success;
        break;
      case MasarBadgeVariant.warning:
        bg = AppColors.warningSurface;
        fg = AppColors.warning;
        break;
      case MasarBadgeVariant.error:
        bg = AppColors.errorSurface;
        fg = AppColors.error;
        break;
      case MasarBadgeVariant.neutral:
        bg = AppColors.surfaceVariant;
        fg = AppColors.textSecondary;
        break;
    }

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
