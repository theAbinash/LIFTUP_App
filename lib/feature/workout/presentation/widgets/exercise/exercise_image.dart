import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ExerciseImage extends StatelessWidget {
  final String imageUrl;

  const ExerciseImage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final logoAsset = isDark
        ? 'assets/images/logo_black_bg.png'
        : 'assets/images/logo_white_bg.png';
    final hasImage = imageUrl.trim().isNotEmpty;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12.r),
      child: hasImage
          ? Image.network(
              imageUrl,
              width: 54.w,
              height: 54.w,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Image.asset(
                logoAsset,
                width: 54.w,
                height: 54.w,
                fit: BoxFit.cover,
              ),
            )
          : Image.asset(
              logoAsset,
              width: 54.w,
              height: 54.w,
              fit: BoxFit.cover,
            ),
    );
  }
}
