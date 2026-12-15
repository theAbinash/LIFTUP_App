import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/database/user_health_local_data_source.dart';
import 'package:liftup/core/errors/error_cubit.dart';
import 'package:liftup/core/services/reminder_service.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/app_radius.dart';
import 'package:liftup/core/theme/theme_cubit.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_loading_view.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_bloc.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_event.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_state.dart';
import 'package:liftup/feature/auth/presentation/pages/login_page.dart';
import 'package:liftup/feature/home/presentation/bloc/home_cubit.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/profile/presentation/pages/data_backup_page.dart';
import 'package:liftup/injection_container.dart' as di;

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<StatefulWidget> createState() => _SettingPage();
}

class _SettingPage extends State<SettingPage> {
  bool _notificationsEnabled = true;
  String _selectedLanguage = 'English';
  String _weightUnit = 'kg';
  String _measurementUnit = 'cm';
  int _defaultRestSeconds = 90;
  int _weekStartDay = 1; // 1 = Mon, 7 = Sun, 6 = Sat
  bool _workoutReminderEnabled = false;
  List<int> _workoutReminderDays = [1, 3, 5];
  TimeOfDay _workoutReminderTime = const TimeOfDay(hour: 18, minute: 0);
  bool _weightReminderEnabled = false;
  List<int> _weightReminderDays = [1, 2, 3, 4, 5, 6, 7];
  TimeOfDay _weightReminderTime = const TimeOfDay(hour: 8, minute: 0);

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  TimeOfDay _parseTime(String? raw, TimeOfDay fallback) {
    if (raw == null || !raw.contains(':')) return fallback;
    final parts = raw.split(':');
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return fallback;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  String _formatTimeStr(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  List<int> _parseDays(String? raw, List<int> fallback) {
    if (raw == null || raw.trim().isEmpty) return fallback;
    final parsed = raw
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .where((d) => d >= 1 && d <= 7)
        .toList();
    return parsed.isEmpty ? fallback : parsed;
  }

  Future<void> _loadSettings() async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    final effectiveId = userId <= 0 ? 1 : userId;
    final data = await di.sl<UserHealthLocalDataSource>().getUserSettings(
      effectiveId,
    );
    if (!mounted || data == null) return;
    setState(() {
      _weightUnit = (data['us_weight_unit'] as String?) ?? 'kg';
      _measurementUnit = (data['us_measurement_unit'] as String?) ?? 'cm';
      _notificationsEnabled =
          ((data['us_notifications_enabled'] as int?) ?? 1) == 1;
      _selectedLanguage = (data['us_language'] as String?) ?? 'English';
      _defaultRestSeconds = (data['us_default_rest_seconds'] as int?) ?? 90;
      _weekStartDay = (data['us_week_start_day'] as int?) ?? 1;
      _workoutReminderEnabled =
          ((data['us_workout_reminder_enabled'] as int?) ?? 0) == 1;
      _workoutReminderDays = _parseDays(
        data['us_workout_reminder_days'] as String?,
        [1, 3, 5],
      );
      _workoutReminderTime = _parseTime(
        data['us_workout_reminder_time'] as String?,
        const TimeOfDay(hour: 18, minute: 0),
      );
      _weightReminderEnabled =
          ((data['us_weight_reminder_enabled'] as int?) ?? 0) == 1;
      _weightReminderDays = _parseDays(
        data['us_weight_reminder_days'] as String?,
        [1, 2, 3, 4, 5, 6, 7],
      );
      _weightReminderTime = _parseTime(
        data['us_weight_reminder_time'] as String?,
        const TimeOfDay(hour: 8, minute: 0),
      );
    });
  }

  Future<void> _persistSettings({ThemeMode? overrideThemeMode}) async {
    final themeMode = overrideThemeMode ?? context.read<ThemeCubit>().state;
    final userId = (await SessionManager.getUserId()) ?? 1;
    final effectiveId = userId <= 0 ? 1 : userId;
    final themeStr = switch (themeMode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await di.sl<UserHealthLocalDataSource>().upsertUserSettings(
      userId: effectiveId,
      weightUnit: _weightUnit,
      measurementUnit: _measurementUnit,
      themeMode: themeStr,
      notificationsEnabled: _notificationsEnabled,
      language: _selectedLanguage,
      defaultRestSeconds: _defaultRestSeconds,
      weekStartDay: _weekStartDay,
      workoutReminderEnabled: _workoutReminderEnabled,
      workoutReminderDays: _workoutReminderDays.join(','),
      workoutReminderTime: _formatTimeStr(_workoutReminderTime),
      weightReminderEnabled: _weightReminderEnabled,
      weightReminderDays: _weightReminderDays.join(','),
      weightReminderTime: _formatTimeStr(_weightReminderTime),
    );
    await ReminderService.instance.syncReminders(
      masterEnabled: _notificationsEnabled,
      workoutEnabled: _workoutReminderEnabled,
      workoutWeekdays: _workoutReminderDays,
      workoutTime: _workoutReminderTime,
      weightEnabled: _weightReminderEnabled,
      weightWeekdays: _weightReminderDays,
      weightTime: _weightReminderTime,
    );
    if (!mounted) return;
    context.read<ProfileCubit>().loadProfile();
    context.read<HomeCubit>().loadDashboard();
  }

  Future<T?> _showOptionBottomSheet<T>({
    required String title,
    required String subtitle,
    required T selectedValue,
    required List<({T value, String label, String? description})> options,
  }) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 22.h),
              decoration: BoxDecoration(
                color: sheetCtx.app.card.withValues(
                  alpha: isDark ? 0.94 : 0.97,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: sheetCtx.app.border,
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: sheetCtx.app.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    SizedBox(height: 14.h),
                    ...options.map((opt) {
                      final isSelected = opt.value == selectedValue;
                      return Padding(
                        padding: EdgeInsets.only(bottom: 8.h),
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.pop(sheetCtx, opt.value);
                          },
                          borderRadius: BorderRadius.circular(14.r),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 12.h,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary.withValues(alpha: 0.12)
                                  : theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(14.r),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : sheetCtx.app.border,
                                width: isSelected ? 1.4 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        opt.label,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: isSelected
                                                  ? AppColors.primary
                                                  : null,
                                            ),
                                      ),
                                      if (opt.description != null) ...[
                                        SizedBox(height: 2.h),
                                        Text(
                                          opt.description!,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color:
                                                    sheetCtx.app.textSecondary,
                                                fontSize: 11.5.sp,
                                              ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  HugeIcon(
                                    icon: HugeIcons.strokeRoundedTick02,
                                    size: 18.sp,
                                    color: AppColors.primary,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<bool> _showConfirmBottomSheet({
    required String title,
    required String message,
    required String confirmLabel,
    bool isDestructive = false,
  }) async {
    HapticFeedback.selectionClick();
    final res = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        final actionColor = isDestructive ? AppColors.error : AppColors.primary;
        return ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 22.h),
              decoration: BoxDecoration(
                color: sheetCtx.app.card.withValues(
                  alpha: isDark ? 0.94 : 0.97,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: sheetCtx.app.border,
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: sheetCtx.app.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: 18.h),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(sheetCtx, false),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 12.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(sheetCtx, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: actionColor,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 12.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: Text(confirmLabel),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    return res ?? false;
  }

  Future<void> _confirmLogout() async {
    final confirmed = await _showConfirmBottomSheet(
      title: 'Log out',
      message:
          'You will be signed out of your account. Your local workout history remains safely stored on this device.',
      confirmLabel: 'Log out',
    );
    if (confirmed && mounted) {
      context.read<AuthBloc>().add(AuthLogoutRequested());
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await _showConfirmBottomSheet(
      title: 'Delete Account',
      message:
          'This will permanently delete your account and profile data. This action cannot be undone.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed && mounted) {
      final userId = await SessionManager.getUserId();
      if (!mounted) return;
      context.read<AuthBloc>().add(
        AuthDeleteAccountRequested(localUserId: userId),
      );
    }
  }

  Future<void> _pickWeightUnit() async {
    final picked = await _showOptionBottomSheet<String>(
      title: 'Weight Unit',
      subtitle:
          'Used for body weight, workout loads, plate calculator, and PR charts. Existing records are converted automatically.',
      selectedValue: _weightUnit,
      options: const [
        (
          value: 'kg',
          label: 'Kilograms (kg)',
          description: 'Metric weight standard',
        ),
        (
          value: 'lbs',
          label: 'Pounds (lbs)',
          description: 'Imperial weight standard',
        ),
      ],
    );
    if (picked != null && mounted) {
      setState(() => _weightUnit = picked);
      await _persistSettings();
    }
  }

  Future<void> _pickMeasurementUnit() async {
    final picked = await _showOptionBottomSheet<String>(
      title: 'Measurement Unit',
      subtitle:
          'Used across waist, chest, arms, thighs, and other body tracking charts.',
      selectedValue: _measurementUnit,
      options: const [
        (
          value: 'cm',
          label: 'Centimeters (cm)',
          description: 'Metric body measurements',
        ),
        (
          value: 'in',
          label: 'Inches (in)',
          description: 'Imperial body measurements',
        ),
      ],
    );
    if (picked != null && mounted) {
      setState(() => _measurementUnit = picked);
      await _persistSettings();
    }
  }

  Future<void> _pickDefaultRestTime() async {
    HapticFeedback.selectionClick();
    const presets = [30, 60, 90, 120, 180];
    final customController = TextEditingController(
      text: _defaultRestSeconds.toString(),
    );
    String? errorText;

    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 22.h),
                  decoration: BoxDecoration(
                    color: sheetCtx.app.card.withValues(
                      alpha: isDark ? 0.94 : 0.97,
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24.r),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 36.w,
                            height: 4.h,
                            decoration: BoxDecoration(
                              color: sheetCtx.app.border,
                              borderRadius: BorderRadius.circular(2.r),
                            ),
                          ),
                        ),
                        SizedBox(height: 14.h),
                        Text(
                          'Default Rest Time',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Applied automatically to new exercises. Existing routines keep their custom rest timers.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: sheetCtx.app.textSecondary,
                            height: 1.35,
                          ),
                        ),
                        SizedBox(height: 14.h),
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children: presets.map((sec) {
                            final selected = sec == _defaultRestSeconds;
                            return ChoiceChip(
                              label: Text('${sec}s'),
                              selected: selected,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                Navigator.pop(sheetCtx, sec);
                              },
                            );
                          }).toList(),
                        ),
                        SizedBox(height: 14.h),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: customController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Custom duration (seconds)',
                                  suffixText: 's',
                                  errorText: errorText,
                                  filled: true,
                                  fillColor: theme.colorScheme.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14.r),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 10.w),
                            SizedBox(
                              height: 52.h,
                              child: ElevatedButton(
                                onPressed: () {
                                  final v = int.tryParse(
                                    customController.text.trim(),
                                  );
                                  if (v == null || v < 10 || v > 600) {
                                    setModalState(
                                      () => errorText = '10–600s',
                                    );
                                    return;
                                  }
                                  HapticFeedback.lightImpact();
                                  Navigator.pop(sheetCtx, v);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14.r),
                                  ),
                                ),
                                child: const Text('Apply'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    customController.dispose();
    if (picked != null && mounted) {
      setState(() => _defaultRestSeconds = picked);
      await _persistSettings();
    }
  }

  Future<void> _pickWeekStartDay() async {
    final picked = await _showOptionBottomSheet<int>(
      title: 'Week Start Day',
      subtitle:
          'Controls when your weekly workout goal, streaks, activity strip, and muscle volume reset.',
      selectedValue: _weekStartDay,
      options: const [
        (
          value: 1,
          label: 'Monday',
          description: 'Standard Monday – Sunday training week',
        ),
        (
          value: 7,
          label: 'Sunday',
          description: 'Calendar Sunday – Saturday week',
        ),
        (
          value: 6,
          label: 'Saturday',
          description: 'Weekend-start training week',
        ),
      ],
    );
    if (picked != null && mounted) {
      setState(() => _weekStartDay = picked);
      await _persistSettings();
    }
  }

  String _weekStartLabel(int day) => switch (day) {
    7 => 'Sunday',
    6 => 'Saturday',
    _ => 'Monday',
  };

  Future<void> _configureReminder({required bool isWorkout}) async {
    bool enabled = isWorkout ? _workoutReminderEnabled : _weightReminderEnabled;
    final days = List<int>.from(
      isWorkout ? _workoutReminderDays : _weightReminderDays,
    );
    TimeOfDay time = isWorkout ? _workoutReminderTime : _weightReminderTime;
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    final saved = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: context.app.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg.r),
        ),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isWorkout ? 'Workout Reminders' : 'Weigh-In Reminders',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Switch.adaptive(
                      value: enabled,
                      activeTrackColor: context.colors.primary,
                      onChanged: (v) async {
                        if (v) {
                          final granted = await ReminderService.instance
                              .requestPermission();
                          if (!granted) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Notification permission denied. Enable it in device settings.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }
                        }
                        setModalState(() => enabled = v);
                      },
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Wrap(
                  spacing: 6.w,
                  children: List.generate(7, (idx) {
                    final dayNum = idx + 1;
                    final selected = days.contains(dayNum);
                    return ChoiceChip(
                      label: Text(dayLabels[idx]),
                      selected: selected,
                      onSelected: (_) {
                        setModalState(() {
                          if (selected) {
                            days.remove(dayNum);
                          } else {
                            days.add(dayNum);
                          }
                        });
                      },
                    );
                  }),
                ),
                SizedBox(height: 12.h),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reminder Time'),
                  trailing: Text(
                    time.format(ctx),
                    style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: ctx,
                      initialTime: time,
                    );
                    if (picked != null) {
                      setModalState(() => time = picked);
                    }
                  },
                ),
                SizedBox(height: 12.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(sheetCtx, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Save Reminder'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        if (isWorkout) {
          _workoutReminderEnabled = enabled;
          _workoutReminderDays = days;
          _workoutReminderTime = time;
        } else {
          _weightReminderEnabled = enabled;
          _weightReminderDays = days;
          _weightReminderTime = time;
        }
      });
      await _persistSettings();
    }
  }

  Future<void> _pickLanguage() async {
    final picked = await _showOptionBottomSheet<String>(
      title: 'App Language',
      subtitle: 'Choose your preferred language for labels and guidance.',
      selectedValue: _selectedLanguage,
      options: const [
        (value: 'English', label: 'English', description: 'Default'),
        (value: 'Spanish', label: 'Spanish', description: 'Español'),
        (value: 'Hindi', label: 'Hindi', description: 'हिन्दी'),
      ],
    );
    if (picked != null && mounted) {
      setState(() => _selectedLanguage = picked);
      await _persistSettings();
    }
  }

  void _showInfoSheet(String title, String body) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.app.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg.r),
        ),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10.h),
            Text(
              body,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.app.textSecondary,
                height: 1.5,
              ),
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentMode = context.watch<ThemeCubit>().state;

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
            (route) => false,
          );
        } else if (state is AuthFailure) {
          context.read<ErrorCubit>().showError(state.error);
        }
      },
      builder: (context, state) {
        if (state is AuthLoading) {
          return const AppScaffold(
            body: AppLoadingView(
              title: 'Updating your account...',
              subtitle: null,
            ),
          );
        }

        return AppScaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Appearance
                _SectionTitle(title: 'Appearance'),
                SizedBox(height: 10.h),
                Container(
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: context.app.card,
                    borderRadius: BorderRadius.circular(AppRadius.lg.r),
                    border: Border.all(color: context.app.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _AppearanceOption(
                          label: 'System',
                          mode: ThemeMode.system,
                          isSelected: currentMode == ThemeMode.system,
                          onTap: () {
                            context.read<ThemeCubit>().setThemeMode(
                              ThemeMode.system,
                            );
                            _persistSettings(overrideThemeMode: ThemeMode.system);
                          },
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _AppearanceOption(
                          label: 'Light',
                          mode: ThemeMode.light,
                          isSelected: currentMode == ThemeMode.light,
                          onTap: () {
                            context.read<ThemeCubit>().setThemeMode(
                              ThemeMode.light,
                            );
                            _persistSettings(overrideThemeMode: ThemeMode.light);
                          },
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _AppearanceOption(
                          label: 'Dark',
                          mode: ThemeMode.dark,
                          isSelected: currentMode == ThemeMode.dark,
                          onTap: () {
                            context.read<ThemeCubit>().setThemeMode(
                              ThemeMode.dark,
                            );
                            _persistSettings(overrideThemeMode: ThemeMode.dark);
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 22.h),

                // 2. App Settings
                _SectionTitle(title: 'App Settings'),
                SizedBox(height: 10.h),
                _SettingsGroup(
                  children: [
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedNotification02,
                      title: 'Notifications',
                      trailing: Switch.adaptive(
                        value: _notificationsEnabled,
                        activeTrackColor: context.colors.primary,
                        onChanged: (val) async {
                          final messenger = ScaffoldMessenger.of(context);
                          if (val) {
                            final granted = await ReminderService.instance
                                .requestPermission();
                            if (!granted) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Notification permission denied.',
                                  ),
                                ),
                              );
                              return;
                            }
                          }
                          if (!mounted) return;
                          setState(() => _notificationsEnabled = val);
                          await _persistSettings();
                        },
                      ),
                      onTap: () async {
                        final next = !_notificationsEnabled;
                        if (next) {
                          final granted = await ReminderService.instance
                              .requestPermission();
                          if (!granted) return;
                        }
                        setState(() => _notificationsEnabled = next);
                        await _persistSettings();
                      },
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedWeightScale01,
                      title: 'Weight Unit',
                      trailing: Text(
                        _weightUnit.toUpperCase(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: _pickWeightUnit,
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedRuler,
                      title: 'Measurement Unit',
                      trailing: Text(
                        _measurementUnit.toUpperCase(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: _pickMeasurementUnit,
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedTimer02,
                      title: 'Default Rest Time',
                      trailing: Text(
                        '${_defaultRestSeconds}s',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: _pickDefaultRestTime,
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedCalendar03,
                      title: 'Week Start Day',
                      trailing: Text(
                        _weekStartLabel(_weekStartDay),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: _pickWeekStartDay,
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedDumbbell01,
                      title: 'Workout Reminders',
                      trailing: Text(
                        _workoutReminderEnabled
                            ? _workoutReminderTime.format(context)
                            : 'Off',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                        ),
                      ),
                      onTap: () => _configureReminder(isWorkout: true),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedClock01,
                      title: 'Weigh-In Reminders',
                      trailing: Text(
                        _weightReminderEnabled
                            ? _weightReminderTime.format(context)
                            : 'Off',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                        ),
                      ),
                      onTap: () => _configureReminder(isWorkout: false),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedDatabaseExport,
                      title: 'Data & Backup',
                      trailing: HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowRight01,
                        size: 18.sp,
                        color: context.app.textSecondary,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DataBackupPage(),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedGlobe02,
                      title: 'Language',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedLanguage,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: context.app.textSecondary,
                              fontSize: 13.sp,
                            ),
                          ),
                          SizedBox(width: 6.w),
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowRight01,
                            size: 18.sp,
                            color: context.app.textSecondary,
                          ),
                        ],
                      ),
                      onTap: _pickLanguage,
                    ),
                  ],
                ),

                SizedBox(height: 22.h),

                // 3. Support & Legal
                _SectionTitle(title: 'Support & Legal'),
                SizedBox(height: 10.h),
                _SettingsGroup(
                  children: [
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedFile01,
                      title: 'Terms & Conditions',
                      onTap: () => _showInfoSheet(
                        'Terms & Conditions',
                        'By using LFTUP, you agree to use the app responsibly for personal fitness tracking and workout logging.',
                      ),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedShield01,
                      title: 'Privacy Policy',
                      onTap: () => _showInfoSheet(
                        'Privacy Policy',
                        'LFTUP stores your workout logs locally and syncs your account profile securely with Firebase Authentication and Cloud Firestore.',
                      ),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedHelpCircle,
                      title: 'Help & Support',
                      onTap: () => _showInfoSheet(
                        'Help & Support',
                        'Need help with your workouts or account? Contact us at abinashdeveloper0@gmail.com.',
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 22.h),

                // 4. Account (Logout & Delete Account)
                _SectionTitle(title: 'Account'),
                SizedBox(height: 10.h),
                _SettingsGroup(
                  children: [
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedLogout01,
                      title: 'Logout',
                      onTap: _confirmLogout,
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedDelete02,
                      title: 'Delete Account',
                      isDestructive: true,
                      onTap: _confirmDeleteAccount,
                    ),
                  ],
                ),

                SizedBox(height: 24.h),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(AppRadius.lg.r),
        border: Border.all(color: context.app.border),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String title;
  final Widget? trailing;
  final bool isDestructive;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.trailing,
    this.isDestructive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive
        ? context.colors.error
        : context.colors.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        child: Row(
          children: [
            HugeIcon(
              icon: icon,
              size: 20.sp,
              color: isDestructive
                  ? context.colors.error
                  : context.colors.primary,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ),
            trailing ??
                HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight01,
                  size: 18.sp,
                  color: isDestructive
                      ? context.colors.error
                      : context.app.textSecondary,
                ),
          ],
        ),
      ),
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  final String label;
  final ThemeMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  const _AppearanceOption({
    required this.label,
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            height: 84.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md.r),
              border: Border.all(
                color: isSelected ? context.colors.primary : context.app.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular((AppRadius.md - 1).r),
              child: Stack(
                children: [
                  if (mode == ThemeMode.system)
                    const Row(
                      children: [
                        Expanded(
                          child: _PhonePreviewHalf(isDark: false, isLeft: true),
                        ),
                        Expanded(
                          child: _PhonePreviewHalf(isDark: true, isLeft: false),
                        ),
                      ],
                    )
                  else
                    _PhonePreviewFull(isDark: mode == ThemeMode.dark),
                  if (isSelected)
                    Positioned(
                      left: 6.w,
                      bottom: 6.h,
                      child: Container(
                        width: 18.w,
                        height: 18.w,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.colors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedTick02,
                          size: 11.sp,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 13.sp,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected
                  ? context.colors.onSurface
                  : context.app.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhonePreviewFull extends StatelessWidget {
  final bool isDark;

  const _PhonePreviewFull({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkSurface : AppColors.lightBackground;
    final phoneBg = isDark ? AppColors.darkCard : AppColors.lightSurface;
    final bar = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final notch = isDark ? Colors.black : Colors.black87;

    return Container(
      color: bg,
      padding: EdgeInsets.only(top: 10.h, left: 10.w, right: 10.w),
      child: Container(
        decoration: BoxDecoration(
          color: phoneBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(10.r)),
          border: Border.all(color: bar, width: 1),
        ),
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
        child: Column(
          children: [
            Container(
              width: 18.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: notch,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              height: 8.h,
              decoration: BoxDecoration(
                color: bar,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(height: 6.h),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(6.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhonePreviewHalf extends StatelessWidget {
  final bool isDark;
  final bool isLeft;

  const _PhonePreviewHalf({required this.isDark, required this.isLeft});

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkSurface : AppColors.lightBackground;
    final phoneBg = isDark ? AppColors.darkCard : AppColors.lightSurface;
    final bar = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final notch = isDark ? Colors.black : Colors.black87;

    return Container(
      color: bg,
      padding: EdgeInsets.only(
        top: 10.h,
        left: isLeft ? 10.w : 0,
        right: isLeft ? 0 : 10.w,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: phoneBg,
          borderRadius: BorderRadius.only(
            topLeft: isLeft ? Radius.circular(10.r) : Radius.zero,
            topRight: isLeft ? Radius.zero : Radius.circular(10.r),
          ),
          border: Border(
            top: BorderSide(color: bar, width: 1),
            left: isLeft ? BorderSide(color: bar, width: 1) : BorderSide.none,
            right: isLeft ? BorderSide.none : BorderSide(color: bar, width: 1),
          ),
        ),
        padding: EdgeInsets.only(
          top: 6.h,
          left: isLeft ? 8.w : 0,
          right: isLeft ? 0 : 8.w,
        ),
        child: Column(
          crossAxisAlignment: isLeft
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              width: 9.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: notch,
                borderRadius: BorderRadius.only(
                  topLeft: isLeft ? Radius.circular(4.r) : Radius.zero,
                  bottomLeft: isLeft ? Radius.circular(4.r) : Radius.zero,
                  topRight: isLeft ? Radius.zero : Radius.circular(4.r),
                  bottomRight: isLeft ? Radius.zero : Radius.circular(4.r),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              height: 8.h,
              margin: EdgeInsets.only(
                left: isLeft ? 0 : 0,
                right: isLeft ? 0 : 0,
              ),
              decoration: BoxDecoration(
                color: bar,
                borderRadius: BorderRadius.only(
                  topLeft: isLeft ? Radius.circular(4.r) : Radius.zero,
                  bottomLeft: isLeft ? Radius.circular(4.r) : Radius.zero,
                  topRight: isLeft ? Radius.zero : Radius.circular(4.r),
                  bottomRight: isLeft ? Radius.zero : Radius.circular(4.r),
                ),
              ),
            ),
            SizedBox(height: 6.h),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.only(
                    topLeft: isLeft ? Radius.circular(6.r) : Radius.zero,
                    topRight: isLeft ? Radius.zero : Radius.circular(6.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
