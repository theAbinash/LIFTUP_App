import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_info.dart';

class ExerciseHeader extends StatelessWidget {
  final String title;
  final String imageUrl;
  final List<String> bodyParts;
  final List<String> equipments;
  final VoidCallback onToggleExpand;
  final Widget? trailing;

  const ExerciseHeader({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.bodyParts,
    required this.equipments,
    required this.onToggleExpand,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl.trim().isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggleExpand,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 14.h, 10.w, 14.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Exercise Thumbnail (clean rounded-square Apple Fitness style)
              Container(
                width: 46.w,
                height: 46.w,
                decoration: BoxDecoration(
                  color: context.colors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: context.app.border.withValues(alpha: 0.6),
                    width: 0.8,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasImage
                    ? Image.network(
                        imageUrl,
                        width: 46.w,
                        height: 46.w,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _FallbackThumb(),
                      )
                    : _FallbackThumb(),
              ),
              SizedBox(width: 12.w),

              // Exercise Name + Muscle/Equipment metadata
              Expanded(
                child: ExerciseInfo(
                  title: title,
                  bodyParts: bodyParts,
                  equipments: equipments,
                ),
              ),

              if (trailing != null) ...[
                SizedBox(width: 4.w),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FallbackThumb extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      isDark
          ? 'assets/images/logo_black_bg.png'
          : 'assets/images/logo_white_bg.png',
      width: 46.w,
      height: 46.w,
      fit: BoxFit.cover,
    );
  }
}
