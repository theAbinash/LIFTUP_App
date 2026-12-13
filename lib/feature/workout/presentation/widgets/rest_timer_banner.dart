import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Timestamp-based rest timer controller that survives backgrounding & restarts.
class RestTimerController extends ChangeNotifier with WidgetsBindingObserver {
  static const _kEndEpochMsKey = 'active_rest_timer_end_ms';
  static const _kPausedRemainingSecKey = 'active_rest_timer_paused_sec';
  static const _kTotalSecKey = 'active_rest_timer_total_sec';
  static const _kLabelKey = 'active_rest_timer_label';

  final SharedPreferences? prefs;
  Timer? _ticker;

  int? _endEpochMs;
  int _totalSeconds = 0;
  int _remainingSeconds = 0;
  bool _isPaused = false;
  bool _isActive = false;
  String? _label;

  RestTimerController({this.prefs}) {
    WidgetsBinding.instance.addObserver(this);
    restore();
  }

  bool get isActive => _isActive;
  bool get isPaused => _isPaused;
  int get remainingSeconds => _remainingSeconds;
  int get totalSeconds => _totalSeconds;
  String? get label => _label;
  double get progress => _totalSeconds > 0
      ? (_remainingSeconds / _totalSeconds).clamp(0.0, 1.0)
      : 0.0;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isActive && !_isPaused) {
      _recalculateRemaining();
    }
  }

  void restore() {
    if (prefs == null) return;
    final savedPaused = prefs!.getInt(_kPausedRemainingSecKey);
    final savedEnd = prefs!.getInt(_kEndEpochMsKey);
    final savedTotal = prefs!.getInt(_kTotalSecKey) ?? 0;
    final savedLabel = prefs!.getString(_kLabelKey);

    if (savedPaused != null && savedPaused > 0) {
      _isActive = true;
      _isPaused = true;
      _remainingSeconds = savedPaused;
      _totalSeconds = savedTotal > 0 ? savedTotal : savedPaused;
      _label = savedLabel;
      notifyListeners();
      return;
    }

    if (savedEnd != null) {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final rem = ((savedEnd - nowMs) / 1000).ceil();
      if (rem > 0) {
        _isActive = true;
        _isPaused = false;
        _endEpochMs = savedEnd;
        _remainingSeconds = rem;
        _totalSeconds = savedTotal > 0 ? savedTotal : rem;
        _label = savedLabel;
        _startTicker();
        notifyListeners();
      } else {
        _clearPersisted();
      }
    }
  }

  void start(int seconds, {String? label}) {
    if (seconds <= 0) return;
    _ticker?.cancel();
    _totalSeconds = seconds;
    _remainingSeconds = seconds;
    _isPaused = false;
    _isActive = true;
    _label = label;
    _endEpochMs = DateTime.now().millisecondsSinceEpoch + (seconds * 1000);
    _persist();
    _startTicker();
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  void pause() {
    if (!_isActive || _isPaused) return;
    _recalculateRemaining(notify: false);
    _ticker?.cancel();
    _isPaused = true;
    _endEpochMs = null;
    _persist();
    notifyListeners();
  }

  void resume() {
    if (!_isActive || !_isPaused) return;
    _isPaused = false;
    _endEpochMs =
        DateTime.now().millisecondsSinceEpoch + (_remainingSeconds * 1000);
    _persist();
    _startTicker();
    notifyListeners();
  }

  void addSeconds(int delta) {
    if (!_isActive) return;
    if (_isPaused) {
      _remainingSeconds = (_remainingSeconds + delta).clamp(0, 3600);
      if (_remainingSeconds > _totalSeconds) _totalSeconds = _remainingSeconds;
      if (_remainingSeconds == 0) {
        skip();
        return;
      }
    } else {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final newEnd = (_endEpochMs ?? nowMs) + (delta * 1000);
      final rem = ((newEnd - nowMs) / 1000).ceil();
      if (rem <= 0) {
        _finish();
        return;
      }
      _endEpochMs = newEnd;
      _remainingSeconds = rem;
      if (rem > _totalSeconds) _totalSeconds = rem;
    }
    _persist();
    notifyListeners();
  }

  void skip() {
    _ticker?.cancel();
    _isActive = false;
    _isPaused = false;
    _remainingSeconds = 0;
    _endEpochMs = null;
    _clearPersisted();
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _recalculateRemaining();
    });
  }

  void _recalculateRemaining({bool notify = true}) {
    if (_endEpochMs == null || _isPaused) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final rem = ((_endEpochMs! - nowMs) / 1000).ceil();
    if (rem <= 0) {
      _finish();
    } else {
      _remainingSeconds = rem;
      if (notify) notifyListeners();
    }
  }

  void _finish() {
    _ticker?.cancel();
    _isActive = false;
    _isPaused = false;
    _remainingSeconds = 0;
    _endEpochMs = null;
    _clearPersisted();
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
    notifyListeners();
  }

  void _persist() {
    if (prefs == null) return;
    prefs!.setInt(_kTotalSecKey, _totalSeconds);
    if (_label != null) {
      prefs!.setString(_kLabelKey, _label!);
    } else {
      prefs!.remove(_kLabelKey);
    }
    if (_isPaused) {
      prefs!.remove(_kEndEpochMsKey);
      prefs!.setInt(_kPausedRemainingSecKey, _remainingSeconds);
    } else if (_endEpochMs != null) {
      prefs!.remove(_kPausedRemainingSecKey);
      prefs!.setInt(_kEndEpochMsKey, _endEpochMs!);
    }
  }

  void _clearPersisted() {
    if (prefs == null) return;
    prefs!.remove(_kEndEpochMsKey);
    prefs!.remove(_kPausedRemainingSecKey);
    prefs!.remove(_kTotalSecKey);
    prefs!.remove(_kLabelKey);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

class RestTimerBanner extends StatelessWidget {
  final RestTimerController controller;

  const RestTimerBanner({super.key, required this.controller});

  String _format(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.isActive) return const SizedBox.shrink();
        final theme = Theme.of(context);
        return Container(
          margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: context.app.card,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: context.colors.primary.withValues(alpha: 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedTimer01,
                    size: 18.sp,
                    color: context.colors.primary,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rest Timer',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: context.app.textSecondary,
                          ),
                        ),
                        Text(
                          _format(controller.remainingSeconds),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _TimerMiniBtn(
                    label: '-15s',
                    onTap: () => controller.addSeconds(-15),
                  ),
                  SizedBox(width: 6.w),
                  _TimerMiniBtn(
                    label: '+15s',
                    onTap: () => controller.addSeconds(15),
                  ),
                  SizedBox(width: 6.w),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: controller.isPaused
                        ? controller.resume
                        : controller.pause,
                    icon: HugeIcon(
                      icon: controller.isPaused
                          ? HugeIcons.strokeRoundedPlay
                          : HugeIcons.strokeRoundedPause,
                      size: 18.sp,
                      color: context.colors.onSurface,
                    ),
                  ),
                  TextButton(
                    onPressed: controller.skip,
                    child: const Text('Skip'),
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(4.r),
                child: LinearProgressIndicator(
                  value: controller.progress,
                  minHeight: 4.h,
                  backgroundColor: context.app.border,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    context.colors.primary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TimerMiniBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _TimerMiniBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: context.colors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: context.colors.primary,
          ),
        ),
      ),
    );
  }
}
