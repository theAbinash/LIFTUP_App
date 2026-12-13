import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

class ExerciseInfo extends StatelessWidget {
  final String title;
  final List<String> bodyParts;
  final List<String> equipments;

  const ExerciseInfo({
    super.key,
    required this.title,
    required this.bodyParts,
    required this.equipments,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      ...bodyParts,
      ...equipments,
    ].where((e) => e.trim().isNotEmpty).join(' • ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.25,
            height: 1.2,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          SizedBox(height: 3.h),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.app.textSecondary,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ],
    );
  }
}
