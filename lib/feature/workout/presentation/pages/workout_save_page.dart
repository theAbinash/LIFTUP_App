import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_confirm_dialog.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/home/presentation/pages/home_layout_page.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/routine_repository.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_event.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_state.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_completed_page.dart';
import 'package:liftup/injection_container.dart' as di;

class WorkoutSavePage extends StatefulWidget {
  final Duration duration;
  final double totalVolumeKg;
  final int completedSets;
  final int totalSets;
  final WorkoutSessionEntity session;

  const WorkoutSavePage({
    super.key,
    required this.duration,
    required this.totalVolumeKg,
    required this.completedSets,
    required this.totalSets,
    required this.session,
  });

  @override
  State<WorkoutSavePage> createState() => _WorkoutSavePageState();
}

class _WorkoutSavePageState extends State<WorkoutSavePage> {
  late final TextEditingController _noteController;
  bool _isSaving = false;
  String _visibility = 'Everyone';
  bool _updateRoutineOnSave = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.session.notes ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }

  Future<void> _saveWorkout() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);

    final notesText = _noteController.text.trim();
    final completedSession = widget.session.copyWith(
      endTime: DateTime.now(),
      totalSets: widget.completedSets,
      totalVolume: widget.totalVolumeKg,
      durationMs: widget.duration.inMilliseconds,
      notes: notesText.isEmpty ? null : notesText,
      isCompleted: true,
    );

    context.read<RoutineBloc>().add(SaveWorkoutData(completedSession));
  }

  Future<void> _discardWorkout() async {
    final discard = await AppConfirmDialog.show(
      context,
      title: 'Discard this workout?',
      message: 'Your completed sets and progress will not be saved.',
      confirmText: 'Discard Workout',
    );
    if (!discard || !mounted) return;

    final wsId = widget.session.workoutSessionId;
    if (wsId != null) {
      await di.sl<RoutineRepository>().discardActiveWorkoutSession(wsId);
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeLayoutPage()),
      (route) => false,
    );
  }

  void _openRoutineSettings() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setModalState) => ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: sheetCtx.app.card.withValues(
                    alpha: isDark ? 0.92 : 0.96,
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(24.r),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 18.h),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 36.w,
                          height: 4.h,
                          decoration: BoxDecoration(
                            color: sheetCtx.app.border,
                            borderRadius: BorderRadius.circular(2.r),
                          ),
                        ),
                        SizedBox(height: 14.h),
                        Text(
                          'Routine Settings',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Update Routine Weights on Save'),
                          subtitle: Text(
                            widget.session.routineId > 0
                                ? 'Sync completed working weights to routine'
                                : 'Available when started from a saved routine',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: sheetCtx.app.textSecondary,
                            ),
                          ),
                          value:
                              widget.session.routineId > 0 &&
                              _updateRoutineOnSave,
                          onChanged: widget.session.routineId > 0
                              ? (val) {
                                  setModalState(
                                    () => _updateRoutineOnSave = val,
                                  );
                                  setState(() => _updateRoutineOnSave = val);
                                }
                              : null,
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
  }

  void _onAddMediaTap() {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Photo & video attachment coming soon.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _pickVisibility() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: sheetCtx.app.card.withValues(
                  alpha: isDark ? 0.92 : 0.96,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 18.h),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 36.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: sheetCtx.app.border,
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Text(
                        'Workout Visibility',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      for (final option in const ['Everyone', 'Only Me'])
                        ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          title: Text(option),
                          trailing: _visibility == option
                              ? HugeIcon(
                                  icon: HugeIcons.strokeRoundedTick02,
                                  size: 18.sp,
                                  color: sheetCtx.colors.primary,
                                )
                              : null,
                          onTap: () {
                            setState(() => _visibility = option);
                            Navigator.pop(sheetCtx);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.of(context).padding.top;
    final headerHeight = topPadding + 56.h;
    final activeExercises = widget.session.exerciseList
        .where((e) => !e.isSkipped)
        .length;

    return BlocListener<RoutineBloc, RoutineState>(
      listener: (context, state) async {
        if (state is SaveWorkoutSuccess) {
          if (_updateRoutineOnSave && widget.session.routineId > 0) {
            await di.sl<RoutineRepository>().applyRoutineTargetUpdates(
              widget.session.routineId,
              state.session,
            );
          }
          if (!context.mounted) return;
          setState(() => _isSaving = false);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => WorkoutCompletedPage(session: state.session),
            ),
          );
        } else if (state is RoutineError) {
          if (mounted) {
            setState(() => _isSaving = false);
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.message)));
          }
        }
      },
      child: AppScaffold(
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: Stack(
            children: [
              // Scrollable Save Form
              ListView(
                padding: EdgeInsets.fromLTRB(
                  16.w,
                  headerHeight + 14.h,
                  16.w,
                  MediaQuery.of(context).padding.bottom + 28.h,
                ),
                children: [
                  // Hero Summary Card
                  Container(
                    padding: EdgeInsets.all(18.w),
                    decoration: BoxDecoration(
                      color: context.app.card,
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(
                        color: context.app.border.withValues(
                          alpha: isDark ? 0.7 : 0.85,
                        ),
                        width: 0.8,
                      ),
                      boxShadow: isDark
                          ? null
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.session.routineName,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Row(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedCalendar03,
                              size: 14.sp,
                              color: context.colors.primary,
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              DateFormat(
                                'EEE, MMM d • h:mm a',
                              ).format(widget.session.startTime),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: context.app.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16.h),
                        Divider(
                          height: 1,
                          thickness: 0.6,
                          color: context.app.border.withValues(alpha: 0.6),
                        ),
                        SizedBox(height: 14.h),
                        Row(
                          children: [
                            Expanded(
                              child: _SaveStatItem(
                                label: 'Duration',
                                value: _formatDuration(widget.duration),
                              ),
                            ),
                            Container(
                              width: 0.8,
                              height: 28.h,
                              color: context.app.border,
                            ),
                            Expanded(
                              child: _SaveStatItem(
                                label: 'Volume',
                                value:
                                    '${widget.totalVolumeKg.toStringAsFixed(0)} kg',
                              ),
                            ),
                            Container(
                              width: 0.8,
                              height: 28.h,
                              color: context.app.border,
                            ),
                            Expanded(
                              child: _SaveStatItem(
                                label: 'Sets',
                                value:
                                    '${widget.completedSets}/${widget.totalSets}',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 14.h),

                  // Add Photo / Video Card
                  InkWell(
                    onTap: _onAddMediaTap,
                    borderRadius: BorderRadius.circular(18.r),
                    child: Container(
                      padding: EdgeInsets.all(14.w),
                      decoration: BoxDecoration(
                        color: context.app.card,
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(
                          color: context.app.border.withValues(
                            alpha: isDark ? 0.7 : 0.85,
                          ),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52.w,
                            height: 52.w,
                            decoration: BoxDecoration(
                              color: context.colors.primary.withValues(
                                alpha: 0.10,
                              ),
                              borderRadius: BorderRadius.circular(14.r),
                              border: Border.all(
                                color: context.colors.primary.withValues(
                                  alpha: 0.35,
                                ),
                                width: 0.8,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: HugeIcon(
                              icon: HugeIcons.strokeRoundedImageAdd01,
                              size: 22.sp,
                              color: context.colors.primary,
                            ),
                          ),
                          SizedBox(width: 14.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add a photo / video',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  'Capture a post-workout snapshot',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: context.app.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowRight01,
                            size: 16.sp,
                            color: context.app.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 14.h),

                  // Workout Notes Card
                  Container(
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: context.app.card,
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(
                        color: context.app.border.withValues(
                          alpha: isDark ? 0.7 : 0.85,
                        ),
                        width: 0.8,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedNote01,
                              size: 16.sp,
                              color: context.colors.primary,
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              'Workout Notes',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        TextField(
                          controller: _noteController,
                          maxLines: 4,
                          minLines: 2,
                          style: theme.textTheme.bodyMedium,
                          decoration: InputDecoration(
                            hintText:
                                'How did your workout feel? Add notes on energy, PRs, or form...',
                            hintStyle: theme.textTheme.bodyMedium?.copyWith(
                              color: context.app.textSecondary.withValues(
                                alpha: 0.65,
                              ),
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 14.h),

                  // Grouped Details Card
                  Container(
                    decoration: BoxDecoration(
                      color: context.app.card,
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(
                        color: context.app.border.withValues(
                          alpha: isDark ? 0.7 : 0.85,
                        ),
                        width: 0.8,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        _DetailRowTile(
                          icon: HugeIcons.strokeRoundedDumbbell01,
                          title: 'Exercises Completed',
                          value: '$activeExercises',
                        ),
                        Divider(
                          height: 0.6,
                          thickness: 0.6,
                          indent: 52.w,
                          color: context.app.border.withValues(alpha: 0.6),
                        ),
                        _DetailRowTile(
                          icon: HugeIcons.strokeRoundedView,
                          title: 'Visibility',
                          value: _visibility,
                          onTap: _pickVisibility,
                        ),
                        Divider(
                          height: 0.6,
                          thickness: 0.6,
                          indent: 52.w,
                          color: context.app.border.withValues(alpha: 0.6),
                        ),
                        _DetailRowTile(
                          icon: HugeIcons.strokeRoundedSettings01,
                          title: 'Routine Settings',
                          value: widget.session.routineId > 0
                              ? (_updateRoutineOnSave ? 'Auto-sync' : 'Keep')
                              : 'None',
                          onTap: _openRoutineSettings,
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 22.h),

                  // Destructive Discard Button
                  SizedBox(
                    width: double.infinity,
                    height: 46.h,
                    child: TextButton.icon(
                      onPressed: _discardWorkout,
                      icon: HugeIcon(
                        icon: HugeIcons.strokeRoundedDelete02,
                        size: 17.sp,
                        color: AppColors.error,
                      ),
                      label: const Text(
                        'Discard Workout',
                        style: TextStyle(
                          color: AppColors.error,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.error.withValues(
                          alpha: 0.09,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Floating Translucent Top Bar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        8.w,
                        topPadding + 6.h,
                        14.w,
                        8.h,
                      ),
                      decoration: BoxDecoration(
                        color: theme.scaffoldBackgroundColor.withValues(
                          alpha: isDark ? 0.78 : 0.84,
                        ),
                        border: Border(
                          bottom: BorderSide(
                            color: context.app.border.withValues(alpha: 0.45),
                            width: 0.6,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: HugeIcon(
                              icon: HugeIcons.strokeRoundedArrowLeft01,
                              size: 20.sp,
                              color: context.colors.onSurface,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Save Workout',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            onPressed: _isSaving ? null : _saveWorkout,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: context.colors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              minimumSize: Size(72.w, 34.h),
                              padding: EdgeInsets.symmetric(horizontal: 14.w),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Save',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveStatItem extends StatelessWidget {
  final String label;
  final String value;

  const _SaveStatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: context.app.textSecondary,
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _DetailRowTile extends StatelessWidget {
  final dynamic icon;
  final String title;
  final String value;
  final VoidCallback? onTap;

  const _DetailRowTile({
    required this.icon,
    required this.title,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
        child: Row(
          children: [
            Container(
              width: 30.w,
              height: 30.w,
              decoration: BoxDecoration(
                color: context.colors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8.r),
              ),
              alignment: Alignment.center,
              child: HugeIcon(
                icon: icon,
                size: 16.sp,
                color: context.colors.primary,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.app.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (onTap != null) ...[
              SizedBox(width: 4.w),
              HugeIcon(
                icon: HugeIcons.strokeRoundedArrowRight01,
                size: 16.sp,
                color: context.app.textSecondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
