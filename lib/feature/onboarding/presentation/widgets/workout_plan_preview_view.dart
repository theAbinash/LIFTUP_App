import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/feature/onboarding/domain/entities/generated_workout_plan_entity.dart';

class WorkoutPlanPreviewView extends StatelessWidget {
  final GeneratedWorkoutPlanEntity plan;
  final bool isSaving;
  final VoidCallback onBack;
  final VoidCallback onRegenerate;
  final VoidCallback onSaveAndStart;

  const WorkoutPlanPreviewView({
    super.key,
    required this.plan,
    required this.isSaving,
    required this.onBack,
    required this.onRegenerate,
    required this.onSaveAndStart,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.of(context).padding.top;
    final headerHeight = topPadding + 56.h;
    final bottomHeight = MediaQuery.of(context).padding.bottom + 76.h;
    final logoAsset = isDark
        ? 'assets/images/logo_black_bg.png'
        : 'assets/images/logo_white_bg.png';

    return Stack(
      children: [
        ListView(
          padding: EdgeInsets.fromLTRB(
            16.w,
            headerHeight + 14.h,
            16.w,
            bottomHeight + 18.h,
          ),
          children: [
            // Program Summary Hero Card
            Container(
              padding: EdgeInsets.all(18.w),
              decoration: BoxDecoration(
                color: context.app.card,
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(
                  color: context.app.border.withValues(
                    alpha: isDark ? 0.7 : 0.85,
                  ),
                  width: 0.8,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 9.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          'AI PERSONALIZED SPLIT',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    plan.programName,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    plan.summary,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.app.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 16.h),

            // Day Cards
            ...plan.days.map(
              (day) => Container(
                margin: EdgeInsets.only(bottom: 12.h),
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: context.app.card,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(
                    color: context.app.border.withValues(
                      alpha: isDark ? 0.7 : 0.85,
                    ),
                    width: 0.8,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            day.dayTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        Text(
                          '${day.exercises.length} exercises',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: context.app.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      day.focus,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Divider(
                      height: 1,
                      thickness: 0.6,
                      color: context.app.border.withValues(alpha: 0.6),
                    ),
                    SizedBox(height: 10.h),
                    ...day.exercises.map((item) {
                      final imgUrl = item.exercise.exerciseImageUrl.trim();
                      return Padding(
                        padding: EdgeInsets.only(bottom: 10.h),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10.r),
                              child: imgUrl.isNotEmpty
                                  ? Image.network(
                                      imgUrl,
                                      width: 40.w,
                                      height: 40.w,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Image.asset(
                                        logoAsset,
                                        width: 40.w,
                                        height: 40.w,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : Image.asset(
                                      logoAsset,
                                      width: 40.w,
                                      height: 40.w,
                                      fit: BoxFit.cover,
                                    ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.exercise.exerciseName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${item.sets} sets × ${item.reps} reps • ${item.restSeconds}s rest',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: context.app.textSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),

        // Floating Frosted Top Header
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  8.w,
                  topPadding + 6.h,
                  14.w,
                  10.h,
                ),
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
                child: Row(
                  children: [
                    IconButton(
                      onPressed: isSaving ? null : onBack,
                      icon: HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowLeft01,
                        size: 20.sp,
                        color: context.colors.onSurface,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Your Workout Plan',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    SizedBox(width: 44.w),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Floating Frosted Bottom Bar (Regenerate + Save & Start)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  16.w,
                  10.h,
                  16.w,
                  MediaQuery.of(context).padding.bottom + 12.h,
                ),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor.withValues(
                    alpha: isDark ? 0.82 : 0.88,
                  ),
                  border: Border(
                    top: BorderSide(
                      color: context.app.border.withValues(alpha: 0.45),
                      width: 0.6,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: isSaving
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              onRegenerate();
                            },
                      icon: HugeIcon(
                        icon: HugeIcons.strokeRoundedRefresh,
                        size: 16.sp,
                        color: context.colors.onSurface,
                      ),
                      label: const Text('Regenerate'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size(0, 46.h),
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        side: BorderSide(color: context.app.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: SizedBox(
                        height: 46.h,
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () {
                                  HapticFeedback.mediumImpact();
                                  onSaveAndStart();
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.colors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Save & Start',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
