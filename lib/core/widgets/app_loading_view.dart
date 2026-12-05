import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:lottie/lottie.dart';

class AppLoadingView extends StatelessWidget {
  final String title;
  final String? subtitle;

  const AppLoadingView({
    super.key,
    this.title = 'We are personalizing your\nLFTUP experience.',
    this.subtitle = 'Getting your workouts and progress ready...',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Lottie.asset(
              'assets/animations/lftup_runner_loading.json',
              width: 260.w,
              repeat: true,
            ),
            SizedBox(height: 16.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 18.sp,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
            if (subtitle != null) ...[
              SizedBox(height: 10.h),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 13.sp,
                  color: context.app.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
