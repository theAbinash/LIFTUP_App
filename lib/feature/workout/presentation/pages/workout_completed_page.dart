import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_card.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/home/presentation/pages/home_layout_page.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_summary_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/routine_repository.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_event.dart';
import 'package:liftup/injection_container.dart' as di;

class WorkoutCompletedPage extends StatefulWidget {
  final WorkoutSessionEntity session;

  const WorkoutCompletedPage({super.key, required this.session});

  @override
  State<WorkoutCompletedPage> createState() => _WorkoutCompletedPageState();
}

class _WorkoutCompletedPageState extends State<WorkoutCompletedPage> {
  bool _loading = true;
  late WorkoutSummaryStats _stats;
  List<WorkoutPersonalRecord> _prs = const [];
  List<RoutineTargetDiffItem> _targetDiffs = const [];
  bool _routineDecisionMade = false;
  bool _routineUpdated = false;
  bool _updatingRoutine = false;

  RoutineRepository get _repo => di.sl<RoutineRepository>();

  @override
  void initState() {
    super.initState();
    _stats = WorkoutSummaryCalculator.computeStats(widget.session);
    _loadSummaryDetails();
  }

  Future<void> _loadSummaryDetails() async {
    try {
      final exIds = widget.session.exerciseList
          .map((e) => e.exerciseId)
          .where((id) => id > 0)
          .toSet()
          .toList();

      final musclesMap = await _repo.getExerciseMusclesMap(exIds);
      final prs = await _repo.detectPersonalRecords(widget.session);
      final diffs = widget.session.routineId > 0
          ? await _repo.previewRoutineTargetUpdates(
              widget.session.routineId,
              widget.session,
            )
          : const <RoutineTargetDiffItem>[];

      if (!mounted) return;
      setState(() {
        _stats = WorkoutSummaryCalculator.computeStats(
          widget.session,
          musclesMap: musclesMap,
        );
        _prs = prs;
        _targetDiffs = diffs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }

  String _formatVal(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  Future<void> _applyRoutineUpdate() async {
    setState(() => _updatingRoutine = true);
    await _repo.applyRoutineTargetUpdates(
      widget.session.routineId,
      widget.session,
    );
    if (!mounted) return;
    try {
      context.read<RoutineBloc>().add(LoadRoutine());
    } catch (_) {}
    setState(() {
      _updatingRoutine = false;
      _routineDecisionMade = true;
      _routineUpdated = true;
    });
  }

  void _showReviewChangesSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.app.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: context.app.border,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                'Routine Target Changes',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 10.h),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: 320.h),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _targetDiffs.length,
                  separatorBuilder: (_, __) => Divider(color: context.app.border),
                  itemBuilder: (_, i) {
                    final d = _targetDiffs[i];
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${d.exerciseName} • Set ${d.setIndex}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${_formatVal(d.oldWeight ?? 0)} kg × ${d.oldReps ?? 0}  →  ${_formatVal(d.newWeight ?? 0)} kg × ${d.newReps ?? 0}',
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sortedMuscles = _stats.musclesWorked.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final totalMuscleScore = sortedMuscles.fold<double>(
      0,
      (sum, e) => sum + e.value,
    );

    return AppScaffold(
      appBar: AppBar(
        title: const Text('Workout Summary'),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
        children: [
          // Celebration Header
          AppCard(
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedChampion,
                    size: 28.sp,
                    color: AppColors.success,
                  ),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Workout Complete!',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        widget.session.routineName,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: context.app.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 14.h),

          // Stats Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10.h,
            crossAxisSpacing: 10.w,
            childAspectRatio: 1.9,
            children: [
              _StatTile(
                label: 'Duration',
                value: _formatDuration(_stats.duration),
                icon: HugeIcons.strokeRoundedTimer01,
              ),
              _StatTile(
                label: 'Total Volume',
                value: '${_stats.totalVolumeKg.toStringAsFixed(0)} kg',
                icon: HugeIcons.strokeRoundedDumbbell01,
              ),
              _StatTile(
                label: 'Working Sets',
                value:
                    '${_stats.totalWorkingSets} (${_stats.totalCompletedSets} total)',
                icon: HugeIcons.strokeRoundedCheckmarkCircle02,
              ),
              _StatTile(
                label: 'Total Reps',
                value:
                    '${_stats.totalReps} reps • ${_stats.exercisesCompleted} ex',
                icon: HugeIcons.strokeRoundedRepeat,
              ),
            ],
          ),

          if (_loading) ...[
            SizedBox(height: 20.h),
            const Center(child: CircularProgressIndicator()),
          ],

          // Personal Records
          if (_prs.isNotEmpty) ...[
            SizedBox(height: 16.h),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedAward01,
                        size: 20.sp,
                        color: AppColors.warning,
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        'Personal Records (${_prs.length})',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  ..._prs.map(
                    (pr) => Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              'PR',
                              style: TextStyle(
                                color: AppColors.warning,
                                fontWeight: FontWeight.w800,
                                fontSize: 11.sp,
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pr.exerciseName,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  pr.recordType,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: context.app.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            pr.previousBest != null
                                ? '${_formatVal(pr.previousBest!)} → ${_formatVal(pr.newValue)} ${pr.unit}'
                                : '${_formatVal(pr.newValue)} ${pr.unit}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Muscles Worked
          if (sortedMuscles.isNotEmpty) ...[
            SizedBox(height: 16.h),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Muscles Worked',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  ...sortedMuscles.map((entry) {
                    final pct = totalMuscleScore > 0
                        ? (entry.value / totalMuscleScore)
                        : 0.0;
                    return Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                entry.key,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${(pct * 100).round()}%',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: context.app.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 4.h),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4.r),
                            child: LinearProgressIndicator(
                              value: pct.clamp(0.0, 1.0),
                              minHeight: 6.h,
                              backgroundColor: context.app.border,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                context.colors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],

          // Update Routine With Today's Weights
          if (widget.session.routineId > 0 && _targetDiffs.isNotEmpty) ...[
            SizedBox(height: 16.h),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Update routine with today's weights?",
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  if (_routineDecisionMade)
                    Text(
                      _routineUpdated
                          ? 'Routine targets updated with your working sets.'
                          : 'Original routine targets kept unchanged.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: _routineUpdated
                            ? AppColors.success
                            : context.app.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else ...[
                    Text(
                      '${_targetDiffs.length} working set target(s) differ from your saved routine.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.app.textSecondary,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    TextButton(
                      onPressed: _showReviewChangesSheet,
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      child: const Text('Review Changes'),
                    ),
                    SizedBox(height: 6.h),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _updatingRoutine
                                ? null
                                : () => setState(() {
                                    _routineDecisionMade = true;
                                    _routineUpdated = false;
                                  }),
                            child: const Text('Keep Original'),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _updatingRoutine
                                ? null
                                : _applyRoutineUpdate,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: context.colors.primary,
                              foregroundColor: Colors.white,
                            ),
                            child: _updatingRoutine
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Update Routine'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],

          SizedBox(height: 24.h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeLayoutPage()),
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 14.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: const Text(
                'Done',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final dynamic icon;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              HugeIcon(icon: icon, size: 15.sp, color: context.colors.primary),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: context.app.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
