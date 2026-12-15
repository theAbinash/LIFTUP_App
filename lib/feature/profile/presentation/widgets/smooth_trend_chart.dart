import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

class TrendChartPoint {
  final DateTime date;
  final double primaryValue; // e.g., 7-day moving average or Est 1RM
  final double? secondaryValue; // e.g., raw daily weight

  const TrendChartPoint({
    required this.date,
    required this.primaryValue,
    this.secondaryValue,
  });
}

class SmoothTrendChart extends StatefulWidget {
  final List<TrendChartPoint> points;
  final String unitLabel;
  final String primaryLabel;
  final String? secondaryLabel;
  final Color? accentColor;
  final String emptyMessage;
  final int decimals;

  const SmoothTrendChart({
    super.key,
    required this.points,
    required this.unitLabel,
    this.primaryLabel = '7d Avg',
    this.secondaryLabel = 'Raw',
    this.accentColor,
    this.emptyMessage = 'Log at least one entry to see your trend.',
    this.decimals = 1,
  });

  @override
  State<SmoothTrendChart> createState() => _SmoothTrendChartState();
}

class _SmoothTrendChartState extends State<SmoothTrendChart> {
  int? _selectedIndex;

  void _updateSelected(double localX, double chartWidth) {
    if (widget.points.isEmpty || chartWidth <= 0) return;
    final count = widget.points.length;
    final idx = count == 1
        ? 0
        : ((localX / chartWidth) * (count - 1)).round().clamp(0, count - 1);
    if (idx != _selectedIndex) {
      HapticFeedback.selectionClick();
      setState(() => _selectedIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = widget.accentColor ?? AppColors.primary;

    if (widget.points.isEmpty) {
      return Container(
        height: 190.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: context.app.border),
        ),
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        child: Text(
          widget.emptyMessage,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.app.textSecondary,
          ),
        ),
      );
    }

    final activeIdx = (_selectedIndex ?? (widget.points.length - 1)).clamp(
      0,
      widget.points.length - 1,
    );
    final activePoint = widget.points[activeIdx];
    final previousPoint = activeIdx > 0 ? widget.points[activeIdx - 1] : null;

    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 12.h),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: context.app.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header readout + Legend (inspired by Sleep Quality reference)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('MMM d, y').format(activePoint.date),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: context.app.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${activePoint.primaryValue.toStringAsFixed(widget.decimals)} ${widget.unitLabel}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (activePoint.secondaryValue != null) ...[
                          SizedBox(width: 8.w),
                          Text(
                            'Raw ${activePoint.secondaryValue!.toStringAsFixed(widget.decimals)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: context.app.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ] else if (previousPoint != null) ...[
                          SizedBox(width: 8.w),
                          Text(
                            'Prev ${previousPoint.primaryValue.toStringAsFixed(widget.decimals)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: context.app.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendItem(
                    color: accent,
                    label: widget.primaryLabel,
                    showDot: true,
                  ),
                  if (widget.secondaryLabel != null) ...[
                    SizedBox(width: 10.w),
                    _LegendItem(
                      color: context.app.textSecondary.withValues(alpha: 0.55),
                      label: widget.secondaryLabel!,
                      showDot: false,
                    ),
                  ],
                ],
              ),
            ],
          ),
          SizedBox(height: 14.h),
          LayoutBuilder(
            builder: (context, constraints) {
              final rightAxisWidth = 36.w;
              final plotWidth = math.max(
                40.0,
                constraints.maxWidth - rightAxisWidth,
              );
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) =>
                    _updateSelected(d.localPosition.dx, plotWidth),
                onHorizontalDragUpdate: (d) =>
                    _updateSelected(d.localPosition.dx, plotWidth),
                onHorizontalDragEnd: (_) =>
                    setState(() => _selectedIndex = null),
                child: SizedBox(
                  height: 155.h,
                  width: constraints.maxWidth,
                  child: CustomPaint(
                    painter: _SmoothTrendPainter(
                      points: widget.points,
                      selectedIndex: activeIdx,
                      accentColor: accent,
                      secondaryColor: context.app.textSecondary.withValues(
                        alpha: 0.45,
                      ),
                      gridColor: context.app.border.withValues(alpha: 0.65),
                      labelColor: context.app.textSecondary,
                      rightAxisWidth: rightAxisWidth,
                      decimals: widget.decimals,
                    ),
                  ),
                ),
              );
            },
          ),
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _buildDateLabels(context),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDateLabels(BuildContext context) {
    final pts = widget.points;
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: context.app.textSecondary,
      fontSize: 10.5.sp,
    );
    if (pts.length == 1) {
      return [Text(DateFormat('MMM d').format(pts.first.date), style: style)];
    }
    if (pts.length == 2) {
      return [
        Text(DateFormat('MMM d').format(pts.first.date), style: style),
        Text(DateFormat('MMM d').format(pts.last.date), style: style),
      ];
    }
    final mid = pts[pts.length ~/ 2];
    return [
      Text(DateFormat('MMM d').format(pts.first.date), style: style),
      Text(DateFormat('MMM d').format(mid.date), style: style),
      Text(DateFormat('MMM d').format(pts.last.date), style: style),
    ];
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool showDot;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.showDot,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10.w, height: 2.h, color: color),
        if (showDot)
          Container(
            width: 7.w,
            height: 7.w,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        SizedBox(width: 4.w),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: context.app.textSecondary,
            fontSize: 10.5.sp,
          ),
        ),
      ],
    );
  }
}

class _SmoothTrendPainter extends CustomPainter {
  final List<TrendChartPoint> points;
  final int selectedIndex;
  final Color accentColor;
  final Color secondaryColor;
  final Color gridColor;
  final Color labelColor;
  final double rightAxisWidth;
  final int decimals;

  _SmoothTrendPainter({
    required this.points,
    required this.selectedIndex,
    required this.accentColor,
    required this.secondaryColor,
    required this.gridColor,
    required this.labelColor,
    required this.rightAxisWidth,
    required this.decimals,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final plotWidth = size.width - rightAxisWidth;
    final topPad = 12.0;
    final bottomPad = 12.0;
    final plotHeight = size.height - topPad - bottomPad;

    double minVal = double.infinity;
    double maxVal = -double.infinity;
    for (final p in points) {
      minVal = math.min(minVal, p.primaryValue);
      maxVal = math.max(maxVal, p.primaryValue);
      if (p.secondaryValue != null) {
        minVal = math.min(minVal, p.secondaryValue!);
        maxVal = math.max(maxVal, p.secondaryValue!);
      }
    }
    if ((maxVal - minVal).abs() < 0.5) {
      minVal -= 1.0;
      maxVal += 1.0;
    } else {
      final pad = (maxVal - minVal) * 0.14;
      minVal -= pad;
      maxVal += pad;
    }

    double yFor(double v) {
      final t = (v - minVal) / (maxVal - minVal);
      return topPad + plotHeight * (1.0 - t);
    }

    double xFor(int idx) {
      if (points.length == 1) return plotWidth / 2;
      return (idx / (points.length - 1)) * plotWidth;
    }

    // Horizontal gridlines & right-aligned Y labels
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8;
    const gridSteps = 3;
    for (int i = 0; i <= gridSteps; i++) {
      final t = i / gridSteps;
      final val = minVal + (maxVal - minVal) * (1 - t);
      final y = topPad + plotHeight * t;
      canvas.drawLine(Offset(0, y), Offset(plotWidth, y), gridPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: val.toStringAsFixed(decimals == 0 ? 0 : 1),
          style: TextStyle(color: labelColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: rightAxisWidth);
      tp.paint(canvas, Offset(plotWidth + 6, y - tp.height / 2));
    }

    // Secondary (Raw) line + dots
    final hasSecondary = points.any((p) => p.secondaryValue != null);
    if (hasSecondary) {
      final secOffsets = <Offset>[];
      for (int i = 0; i < points.length; i++) {
        final v = points[i].secondaryValue;
        if (v != null) {
          secOffsets.add(Offset(xFor(i), yFor(v)));
        }
      }
      if (secOffsets.length >= 2) {
        final secPath = _buildSmoothPath(secOffsets);
        canvas.drawPath(
          secPath,
          Paint()
            ..color = secondaryColor
            ..strokeWidth = 1.4
            ..style = PaintingStyle.stroke,
        );
      }
      final dotPaint = Paint()..color = secondaryColor;
      for (final o in secOffsets) {
        canvas.drawCircle(o, 2.5, dotPaint);
      }
    }

    // Primary curved line + vertical gradient fill
    final primOffsets = List<Offset>.generate(
      points.length,
      (i) => Offset(xFor(i), yFor(points[i].primaryValue)),
    );

    if (primOffsets.length >= 2) {
      final linePath = _buildSmoothPath(primOffsets);
      final fillPath = Path.from(linePath)
        ..lineTo(primOffsets.last.dx, topPad + plotHeight)
        ..lineTo(primOffsets.first.dx, topPad + plotHeight)
        ..close();

      final gradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.28),
          accentColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, topPad, plotWidth, plotHeight));

      canvas.drawPath(fillPath, Paint()..shader = gradient);
      canvas.drawPath(
        linePath,
        Paint()
          ..color = accentColor
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    // Highlighted / selected point dot with subtle halo
    final activeOffset = primOffsets[selectedIndex];
    canvas.drawCircle(
      activeOffset,
      9,
      Paint()..color = accentColor.withValues(alpha: 0.20),
    );
    canvas.drawCircle(activeOffset, 5, Paint()..color = accentColor);
    canvas.drawCircle(
      activeOffset,
      2.2,
      Paint()..color = Colors.white,
    );
  }

  Path _buildSmoothPath(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant _SmoothTrendPainter oldDelegate) => true;
}
