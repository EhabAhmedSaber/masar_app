import 'package:flutter/material.dart';
import '../animations/scale_tap.dart';
import '../constants/app_colors.dart';

enum MasarButtonVariant { primary, outlined, secondary, danger }

class MasarButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final MasarButtonVariant variant;
  final IconData? icon;
  final double height;
  final double? width;
  final double borderRadius;

  const MasarButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.variant = MasarButtonVariant.primary,
    this.icon,
    this.height = 50,
    this.width,
    this.borderRadius = 14,
  });

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color foregroundColor;
    BorderSide? border;

    switch (variant) {
      case MasarButtonVariant.primary:
        backgroundColor = AppColors.primary;
        foregroundColor = AppColors.textWhite;
        border = BorderSide.none;
        break;
      case MasarButtonVariant.outlined:
        backgroundColor = Colors.transparent;
        foregroundColor = AppColors.primary;
        border = const BorderSide(color: AppColors.primary, width: 1.5);
        break;
      case MasarButtonVariant.secondary:
        backgroundColor = AppColors.accent;
        foregroundColor = AppColors.textWhite;
        border = BorderSide.none;
        break;
      case MasarButtonVariant.danger:
        backgroundColor = AppColors.error;
        foregroundColor = AppColors.textWhite;
        border = BorderSide.none;
        break;
    }

    final isEnabled = onPressed != null && !isLoading;

    final child = Container(
      height: height,
      width: width ?? double.infinity,
      decoration: BoxDecoration(
        color: isEnabled ? backgroundColor : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(borderRadius),
        border: border != BorderSide.none ? Border.fromBorderSide(border) : null,
        boxShadow: isEnabled && variant == MasarButtonVariant.primary
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: isLoading
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(
                  variant == MasarButtonVariant.outlined
                      ? AppColors.primary
                      : AppColors.textWhite,
                ),
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: foregroundColor),
                  const SizedBox(width: 8),
                ],
                Text(
                  text,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isEnabled ? foregroundColor : AppColors.textTertiary,
                  ),
                ),
              ],
            ),
    );

    return ScaleTap(
      onTap: isEnabled ? onPressed : null,
      child: child,
    );
  }
}
