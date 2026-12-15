import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

class RestTimerButton extends StatelessWidget {
  final bool enabled;
  final int? seconds;
  final VoidCallback onTap;

  const RestTimerButton({
    super.key,
    required this.enabled,
    required this.seconds,
    required this.onTap,
  });

  String get _label {
    if (!enabled || (seconds ?? 0) <= 0) return 'Rest Timer: Off';
    final s = seconds ?? 0;
    final min = s ~/ 60;
    final sec = s % 60;
    if (min == 0) return 'Rest: ${sec}s';
    if (sec == 0) return 'Rest: ${min}m';
    return 'Rest: ${min}m ${sec}s';
  }

  @override
  Widget build(BuildContext context) {
    final isActive = enabled && (seconds ?? 0) > 0;
    final fgColor = isActive
        ? context.colors.primary
        : context.app.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 10.w),
        decoration: BoxDecoration(
          color: isActive
              ? context.colors.primary.withValues(alpha: 0.10)
              : context.app.border.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedTimer01,
              size: 16.sp,
              color: fgColor,
            ),
            SizedBox(width: 6.w),
            Text(
              _label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: fgColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
