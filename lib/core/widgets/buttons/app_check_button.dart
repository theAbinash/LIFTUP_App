import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

class AppCheckButton extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const AppCheckButton({
    super.key,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        onChanged?.call(!value);
      },
      child: Padding(
        padding: EdgeInsets.all(4.w),
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          width: 22.w,
          height: 22.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: value ? AppColors.success : Colors.transparent,
            border: Border.all(
              width: 1.5,
              color: value
                  ? AppColors.success
                  : context.app.textSecondary.withValues(alpha: 0.45),
            ),
          ),
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 140),
            child: value
                ? HugeIcon(
                    key: const ValueKey(true),
                    icon: HugeIcons.strokeRoundedTick02,
                    size: 13.sp,
                    color: Colors.white,
                  )
                : const SizedBox.shrink(key: ValueKey(false)),
          ),
        ),
      ),
    );
  }
}
