import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';

class ComebackPromptCard extends StatefulWidget {
  final ComebackPromptData prompt;
  final void Function(RoutineEntity? suggestedRoutine) onStartComeback;
  final VoidCallback onDismiss;

  const ComebackPromptCard({
    super.key,
    required this.prompt,
    required this.onStartComeback,
    required this.onDismiss,
  });

  @override
  State<ComebackPromptCard> createState() => _ComebackPromptCardState();
}

class _ComebackPromptCardState extends State<ComebackPromptCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.prompt.isVisible) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isInactive = widget.prompt.type == ComebackPromptType.inactiveReturn;
    final routine = widget.prompt.suggestedRoutine;

    final title = isInactive ? 'Welcome Back!' : 'Ready for Day 1';
    final subtitle = isInactive
        ? (routine != null
              ? "It's been ${widget.prompt.daysSinceLastWorkout} days. Ease back in with a lighter ${routine.routineName} session."
              : "It's been a little while. Start with a lighter session and build your momentum again.")
        : 'Start with a simple session and log your first set today.';
    final buttonLabel = isInactive
        ? 'Start Comeback Workout'
        : 'Start First Workout';

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34.w,
                height: 34.w,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Center(
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedSparkles,
                    size: 18.sp,
                    color: AppColors.primary,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  widget.onDismiss();
                },
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedCancel01,
                  size: 16.sp,
                  color: context.app.textSecondary,
                ),
                tooltip: 'Dismiss',
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.app.textSecondary,
              height: 1.4,
            ),
          ),
          SizedBox(height: 12.h),
          GestureDetector(
            onTapDown: (_) => setState(() => _isPressed = true),
            onTapUp: (_) {
              setState(() => _isPressed = false);
              HapticFeedback.lightImpact();
              widget.onStartComeback(routine);
            },
            onTapCancel: () => setState(() => _isPressed = false),
            child: AnimatedScale(
              scale: _isPressed ? 0.97 : 1.0,
              duration: const Duration(milliseconds: 100),
              curve: Curves.easeOutCubic,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 11.h),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                alignment: Alignment.center,
                child: Text(
                  buttonLabel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
