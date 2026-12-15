import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/weight_converter.dart';
import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';

class PrHighlightCard extends StatefulWidget {
  final HomePrHighlight highlight;
  final String weightUnit;
  final VoidCallback onTap;

  const PrHighlightCard({
    super.key,
    required this.highlight,
    required this.weightUnit,
    required this.onTap,
  });

  @override
  State<PrHighlightCard> createState() => _PrHighlightCardState();
}

class _PrHighlightCardState extends State<PrHighlightCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final h = widget.highlight;

    final performanceText = h.weightKg > 0
        ? '${WeightConverter.formatWeight(h.weightKg, unit: widget.weightUnit)} × ${h.reps} reps'
        : '${h.reps} reps';

    final badgeLabel = h.isNewFromLatestSession
        ? 'NEW PERSONAL BEST'
        : 'PERSONAL BEST';

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: context.app.card,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: h.isNewFromLatestSession
                  ? AppColors.secondary.withValues(alpha: 0.45)
                  : context.app.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42.w,
                height: 42.w,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Center(
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedChampion,
                    size: 20.sp,
                    color: AppColors.secondary,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      badgeLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      h.exerciseName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      h.isNewFromLatestSession
                          ? '$performanceText · Your strongest performance yet'
                          : performanceText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.app.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              HugeIcon(
                icon: HugeIcons.strokeRoundedArrowRight01,
                size: 16.sp,
                color: context.app.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
