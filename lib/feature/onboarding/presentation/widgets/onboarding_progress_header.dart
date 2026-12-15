import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

class OnboardingProgressHeader extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final bool showBack;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  const OnboardingProgressHeader({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.showBack,
    required this.onBack,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.of(context).padding.top;
    final progress = (currentStep + 1) / totalSteps;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: EdgeInsets.fromLTRB(8.w, topPadding + 6.h, 12.w, 10.h),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor.withValues(
              alpha: isDark ? 0.80 : 0.86,
            ),
            border: Border(
              bottom: BorderSide(
                color: context.app.border.withValues(alpha: 0.45),
                width: 0.6,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 44.w,
                    child: showBack
                        ? IconButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              onBack();
                            },
                            icon: HugeIcon(
                              icon: HugeIcons.strokeRoundedArrowLeft01,
                              size: 20.sp,
                              color: context.colors.onSurface,
                            ),
                          )
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      'Step ${currentStep + 1} of $totalSteps',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: context.app.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onSkip();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: context.app.textSecondary,
                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                    ),
                    child: const Text(
                      'Skip',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4.r),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    builder: (_, val, __) => LinearProgressIndicator(
                      value: val,
                      minHeight: 4.h,
                      backgroundColor: context.app.border.withValues(
                        alpha: 0.45,
                      ),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        context.colors.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
