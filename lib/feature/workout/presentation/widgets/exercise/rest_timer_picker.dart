import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

class RestTimerPicker {
  static const List<int> _presetsSeconds = [30, 45, 60, 90, 120, 180, 300];

  static String formatDuration(int seconds) {
    if (seconds <= 0) return 'Off';
    final min = seconds ~/ 60;
    final sec = seconds % 60;
    if (min == 0) return '${sec}s';
    if (sec == 0) return '${min}m';
    return '${min}m ${sec}s';
  }

  static Future<void> show(
    BuildContext context, {
    required bool currentEnabled,
    required int? currentSeconds,
    required void Function(bool enabled, int? seconds) onChanged,
  }) {
    final initialSeconds =
        (currentSeconds != null && currentSeconds > 0) ? currentSeconds : 90;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RestTimerSheetContent(
        initialEnabled: currentEnabled && (currentSeconds ?? 90) > 0,
        initialSeconds: initialSeconds.clamp(5, 300),
        onChanged: onChanged,
      ),
    );
  }
}

class _RestTimerSheetContent extends StatefulWidget {
  final bool initialEnabled;
  final int initialSeconds;
  final void Function(bool enabled, int? seconds) onChanged;

  const _RestTimerSheetContent({
    required this.initialEnabled,
    required this.initialSeconds,
    required this.onChanged,
  });

  @override
  State<_RestTimerSheetContent> createState() => _RestTimerSheetContentState();
}

class _RestTimerSheetContentState extends State<_RestTimerSheetContent> {
  late bool _enabled;
  late int _seconds;

  @override
  void initState() {
    super.initState();
    _enabled = widget.initialEnabled;
    _seconds = widget.initialSeconds;
  }

  void _setSeconds(int newVal, {bool haptic = true}) {
    final clamped = newVal.clamp(5, 300);
    if (clamped == _seconds && _enabled) return;
    if (haptic) HapticFeedback.selectionClick();
    setState(() {
      _enabled = true;
      _seconds = clamped;
    });
  }

  void _stepSeconds(int delta) {
    _setSeconds((_seconds + delta).clamp(5, 300));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: context.app.card.withValues(alpha: isDark ? 0.92 : 0.96),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.6),
                width: 0.8,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 20.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Container(
                    width: 36.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: context.app.border,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                  SizedBox(height: 14.h),

                  // Header with instant ON/OFF toggle
                  Row(
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedTimer01,
                        size: 20.sp,
                        color: context.colors.primary,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          'Rest Timer',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: _enabled,
                        activeTrackColor: context.colors.primary,
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          setState(() => _enabled = val);
                        },
                      ),
                    ],
                  ),
                  SizedBox(height: 18.h),

                  // Hero readout + -5s / +5s stepper controls
                  AnimatedOpacity(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    opacity: _enabled ? 1.0 : 0.42,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _PressScaleButton(
                          onTap: () => _stepSeconds(-5),
                          child: Container(
                            width: 44.w,
                            height: 44.w,
                            decoration: BoxDecoration(
                              color: context.app.border.withValues(alpha: 0.45),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '-5s',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 24.w),
                        SizedBox(
                          width: 148.w,
                          child: Center(
                            child: Text(
                              _enabled
                                  ? RestTimerPicker.formatDuration(_seconds)
                                  : 'Off',
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: _enabled
                                    ? context.colors.onSurface
                                    : context.app.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 24.w),
                        _PressScaleButton(
                          onTap: () => _stepSeconds(5),
                          child: Container(
                            width: 44.w,
                            height: 44.w,
                            decoration: BoxDecoration(
                              color: context.app.border.withValues(alpha: 0.45),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '+5s',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 14.h),

                  // 1:1 Direct Manipulation Scrubber (5s to 300s)
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 6.h,
                      activeTrackColor: _enabled
                          ? context.colors.primary
                          : context.app.border,
                      inactiveTrackColor: context.app.border.withValues(
                        alpha: 0.5,
                      ),
                      thumbColor: Colors.white,
                      overlayColor: context.colors.primary.withValues(
                        alpha: 0.14,
                      ),
                      thumbShape: RoundSliderThumbShape(
                        enabledThumbRadius: 11.r,
                        elevation: 3,
                      ),
                    ),
                    child: Slider(
                      value: _seconds.toDouble(),
                      min: 5,
                      max: 300,
                      divisions: 59,
                      onChanged: (v) {
                        final snapped = ((v / 5).round() * 5).clamp(5, 300);
                        _setSeconds(snapped);
                      },
                    ),
                  ),
                  SizedBox(height: 10.h),

                  // Quick Preset Pills
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    alignment: WrapAlignment.center,
                    children: RestTimerPicker._presetsSeconds.map((preset) {
                      final isSelected = _enabled && _seconds == preset;
                      return _PressScaleButton(
                        onTap: () => _setSeconds(preset),
                        child: AnimatedContainer(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 9.h,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? context.colors.primary
                                : context.app.border.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            RestTimerPicker.formatDuration(preset),
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : context.colors.onSurface,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: 20.h),

                  // Confirm CTA
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        widget.onChanged(_enabled, _enabled ? _seconds : 0);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.colors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                      child: Text(
                        _enabled
                            ? 'Set ${RestTimerPicker.formatDuration(_seconds)}'
                            : 'Turn Off Timer',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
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
    );
  }
}

/// Instant pointer-down scale feedback (100ms ease-out).
class _PressScaleButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _PressScaleButton({required this.child, required this.onTap});

  @override
  State<_PressScaleButton> createState() => _PressScaleButtonState();
}

class _PressScaleButtonState extends State<_PressScaleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: (_pressed && !reduceMotion) ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
