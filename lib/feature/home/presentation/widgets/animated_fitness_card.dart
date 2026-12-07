import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/app_radius.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

class AnimatedFitnessCard extends StatefulWidget {
  const AnimatedFitnessCard({super.key});

  @override
  State<AnimatedFitnessCard> createState() => _AnimatedFitnessCardState();
}

class _AnimatedFitnessCardState extends State<AnimatedFitnessCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        // Smooth progress oscillation between 0.25 and 0.95
        final waveProgress = 0.25 + 0.70 * (0.5 - 0.5 * math.cos(t * 2 * math.pi));
        final steps = 3200 + (t * 10).floor();
        final bpm = 62 + (t * 6).floor();
        final kcal = 349 + (t * 5).floor();
        final capacityPct = (20 + 80 * (0.5 - 0.5 * math.cos(t * 2 * math.pi))).round();

        return Column(
          children: [
            // Gradient-bordered Activity Card (matches left card in reference)
            Container(
              padding: EdgeInsets.all(1.8.w),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22.r),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary,
                    AppColors.secondary,
                    AppColors.primary.withValues(alpha: 0.65),
                  ],
                ),
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: context.app.card,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 36.w,
                              height: 36.w,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: context.colors.primary.withValues(
                                  alpha: 0.14,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: HugeIcon(
                                icon: HugeIcons.strokeRoundedDumbbell01,
                                size: 18.sp,
                                color: context.colors.primary,
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Daily Activity',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15.sp,
                                  ),
                                ),
                                Row(
                                  children: [
                                    HugeIcon(
                                      icon: HugeIcons.strokeRoundedFire,
                                      size: 13.sp,
                                      color: AppColors.secondary,
                                    ),
                                    SizedBox(width: 4.w),
                                    Text(
                                      'Active Streak',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            fontSize: 11.sp,
                                            color: context.app.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        // Live Capacity Ring Badge (matches right ring in reference)
                        _MiniCapacityRing(
                          progress: capacityPct / 100.0,
                          percent: capacityPct,
                        ),
                      ],
                    ),

                    SizedBox(height: 16.h),

                    // Animated Gradient Progress Bar
                    _AnimatedProgressBar(progress: waveProgress),

                    SizedBox(height: 16.h),

                    // Rolling Steps Counter + Live Pulse Waveform
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _RollingNumberText(
                                value: _formatWithComma(steps),
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 26.sp,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Padding(
                                padding: EdgeInsets.only(bottom: 4.h),
                                child: Text(
                                  'Steps',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 12.sp,
                                    color: context.app.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: 34.h,
                                width: double.infinity,
                                child: CustomPaint(
                                  painter: _PulseWavePainter(
                                    phase: t * 2 * math.pi,
                                    waveColor: AppColors.secondary,
                                    gridColor: context.app.border,
                                  ),
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  _RollingNumberText(
                                    value: '$bpm',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15.sp,
                                        ),
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    'BPM',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11.sp,
                                      color: context.app.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 14.h),

                    // Bottom 3-metric pill bar
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: theme.scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(AppRadius.md.r),
                        border: Border.all(color: context.app.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _BottomMetric(
                            icon: HugeIcons.strokeRoundedTarget02,
                            iconColor: AppColors.primary,
                            value: '4.35',
                            unit: 'km',
                          ),
                          _BottomMetric(
                            icon: HugeIcons.strokeRoundedClock01,
                            iconColor: AppColors.success,
                            value: '45',
                            unit: 'min',
                          ),
                          _BottomMetric(
                            icon: HugeIcons.strokeRoundedFire,
                            iconColor: AppColors.secondary,
                            value: '$kcal',
                            unit: 'kcal',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _formatWithComma(int number) {
    final s = number.toString();
    if (s.length <= 3) return s;
    return '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
  }
}

class _AnimatedProgressBar extends StatelessWidget {
  final double progress;

  const _AnimatedProgressBar({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 14.h,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: context.app.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10.r),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: progress.clamp(0.08, 1.0),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.secondary, AppColors.primary],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RollingNumberText extends StatelessWidget {
  final String value;
  final TextStyle? style;

  const _RollingNumberText({required this.value, this.style});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.35),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: Text(value, key: ValueKey(value), style: style),
    );
  }
}

class _MiniCapacityRing extends StatelessWidget {
  final double progress;
  final int percent;

  const _MiniCapacityRing({required this.progress, required this.percent});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48.w,
      height: 48.w,
      child: CustomPaint(
        painter: _RingPainter(
          progress: progress,
          trackColor: context.app.border,
          startColor: AppColors.secondary,
          endColor: AppColors.primary,
        ),
        child: Center(
          child: Text(
            '$percent%',
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.bold,
              color: context.colors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color startColor;
  final Color endColor;

  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.startColor,
    required this.endColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 5.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    final rect = Rect.fromCircle(center: center, radius: radius);
    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [startColor, endColor],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _PulseWavePainter extends CustomPainter {
  final double phase;
  final Color waveColor;
  final Color gridColor;

  _PulseWavePainter({
    required this.phase,
    required this.waveColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 0.7;

    for (var i = 1; i < 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final path = Path();
    for (double x = 0; x <= size.width; x += 2) {
      final norm = x / size.width;
      final y =
          size.height / 2 +
          math.sin(norm * 3.5 * math.pi - phase) * (size.height * 0.28);
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final wavePaint = Paint()
      ..color = waveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant _PulseWavePainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class _BottomMetric extends StatelessWidget {
  final List<List<dynamic>> icon;
  final Color iconColor;
  final String value;
  final String unit;

  const _BottomMetric({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HugeIcon(icon: icon, size: 15.sp, color: iconColor),
        SizedBox(width: 6.w),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 13.sp,
              ),
            ),
            Text(
              unit,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10.sp,
                color: context.app.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
