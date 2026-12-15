import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

class OnboardingOptionCard extends StatefulWidget {
  final String title;
  final String? subtitle;
  final dynamic icon;
  final bool selected;
  final VoidCallback onTap;

  const OnboardingOptionCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  State<OnboardingOptionCard> createState() => _OnboardingOptionCardState();
}

class _OnboardingOptionCardState extends State<OnboardingOptionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: (_pressed && !reduceMotion) ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          margin: EdgeInsets.only(bottom: 10.h),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: widget.selected
                ? context.colors.primary.withValues(alpha: isDark ? 0.16 : 0.08)
                : context.app.card,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: widget.selected
                  ? context.colors.primary
                  : context.app.border.withValues(alpha: 0.75),
              width: widget.selected ? 1.5 : 0.8,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: widget.selected
                      ? context.colors.primary
                      : context.app.border.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(11.r),
                ),
                alignment: Alignment.center,
                child: HugeIcon(
                  icon: widget.icon,
                  size: 19.sp,
                  color: widget.selected
                      ? Colors.white
                      : context.colors.onSurface,
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (widget.subtitle != null) ...[
                      SizedBox(height: 2.h),
                      Text(
                        widget.subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 22.w,
                height: 22.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.selected
                      ? context.colors.primary
                      : Colors.transparent,
                  border: Border.all(
                    color: widget.selected
                        ? context.colors.primary
                        : context.app.textSecondary.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: widget.selected
                    ? HugeIcon(
                        icon: HugeIcons.strokeRoundedTick02,
                        size: 13.sp,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
