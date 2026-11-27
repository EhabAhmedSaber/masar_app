import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class MasarShimmer extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final ShapeBorder? shape;

  const MasarShimmer({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 12,
    this.shape,
  });

  const MasarShimmer.circular({
    super.key,
    required double size,
  })  : width = size,
        height = size,
        borderRadius = size / 2,
        shape = const CircleBorder();

  @override
  State<MasarShimmer> createState() => _MasarShimmerState();
}

class _MasarShimmerState extends State<MasarShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.35, end: 0.85).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: widget.shape != null
              ? ShapeDecoration(
                  shape: widget.shape!,
                  color: AppColors.surfaceVariant.withValues(alpha: _animation.value),
                )
              : BoxDecoration(
                  color: AppColors.surfaceVariant.withValues(alpha: _animation.value),
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                ),
        );
      },
    );
  }
}
