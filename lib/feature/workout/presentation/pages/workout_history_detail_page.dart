import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_card.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_confirm_dialog.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_summary_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/routine_repository.dart';
import 'package:liftup/feature/workout/presentation/controllers/exercise_set_controller_manager.dart';
import 'package:liftup/feature/workout/presentation/pages/exercise_page.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_table_layout.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/workout/workout_exercise_table.dart';
import 'package:liftup/injection_container.dart' as di;

class WorkoutHistoryDetailPage extends StatefulWidget {
  final int workoutSessionId;

  const WorkoutHistoryDetailPage({super.key, required this.workoutSessionId});

  @override
  State<WorkoutHistoryDetailPage> createState() =>
      _WorkoutHistoryDetailPageState();
}

class _WorkoutHistoryDetailPageState extends State<WorkoutHistoryDetailPage> {
  bool _loading = true;
  bool _isEditing = false;
  bool _saving = false;
  bool _hasChanges = false;
  WorkoutSessionEntity? _session;
  late final ExerciseSetControllerManager _controllerManager;
  late final TextEditingController _notesController;

  RoutineRepository get _repo => di.sl<RoutineRepository>();

  @override
  void initState() {
    super.initState();
    _controllerManager = ExerciseSetControllerManager();
    _notesController = TextEditingController();
    _loadDetail();
  }

  @override
  void dispose() {
    _controllerManager.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() => _loading = true);
    final detail = await _repo.getWorkoutSessionDetail(widget.workoutSessionId);
    if (!mounted) return;
    setState(() {
      _session = detail;
      _notesController.text = detail?.notes ?? '';
      _loading = false;
    });
  }

  Future<void> _deleteWorkout() async {
    final confirm = await AppConfirmDialog.show(
      context,
      title: 'Delete Workout?',
      message: 'This workout will be removed from your history.',
      confirmText: 'Delete',
    );
    if (!confirm || !mounted) return;
    await _repo.softDeleteWorkoutSession(widget.workoutSessionId);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  Future<void> _saveEdits() async {
    if (_session == null) return;
    setState(() => _saving = true);
    final notesText = _notesController.text.trim();
    final updated = await _repo.updateHistoricalWorkout(
      _session!.copyWith(notes: notesText.isEmpty ? null : notesText),
    );
    if (!mounted) return;
    setState(() {
      _session = updated;
      _isEditing = false;
      _saving = false;
      _hasChanges = true;
    });
  }

  Future<void> _addExerciseToHistory() async {
    if (_session == null) return;
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const ExercisePage(),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
    if (result != null && result is List<ExerciseEntity> && mounted) {
      setState(() {
        _session!.exerciseList.addAll(
          result.map(
            (ex) => RoutineExerciseEntity(
              exerciseId: ex.exerciseId,
              exerciseName: ex.exerciseName,
              exerciseImageUrl: ex.exerciseImageUrl,
              exerciseType: ex.exerciseType,
              exerciseBodyParts: ex.exerciseBodyParts,
              exerciseEquipments: ex.exerciseEquipments,
              setValueList: [
                RoutineSetEntity(
                  setCount: 1,
                  setWeight: 0,
                  setRepsCount: 0,
                  isCompleted: true,
                  completedAt: _session!.endTime ?? DateTime.now(),
                ),
              ],
            ),
          ),
        );
      });
    }
  }

  String _formatDuration(int? ms) {
    final d = Duration(milliseconds: ms ?? 0);
    if (d.inHours > 0) {
      return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
    }
    if (d.inMinutes > 0) {
      return '${d.inMinutes}m ${d.inSeconds.remainder(60)}s';
    }
    return '${d.inSeconds}s';
  }

  String _setTypeBadge(String type, int setNum) {
    switch (type) {
      case 'warmup':
        return 'W';
      case 'dropset':
        return 'D';
      case 'failure':
        return 'F';
      default:
        return '$setNum';
    }
  }

  String _formatSetMetrics(RoutineExerciseEntity ex, RoutineSetEntity s) {
    final w = s.setWeight;
    final r = s.setRepsCount;
    final dur = s.setDuration;
    final dist = s.setDistance;
    final parts = <String>[];
    if (w != null && w > 0) {
      parts.add('${w % 1 == 0 ? w.toInt() : w} kg');
    }
    if (r != null && r > 0) {
      parts.add('$r reps');
    }
    if (dur != null && dur > 0) {
      parts.add('${dur}s');
    }
    if (dist != null && dist > 0) {
      parts.add('${dist}m');
    }
    if (parts.isEmpty) return '-';
    return parts.join(' × ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _hasChanges);
        }
      },
      child: AppScaffold(
        appBar: AppBar(
          title: Text(_session?.routineName ?? 'Workout Details'),
          centerTitle: true,
          actions: [
            if (_session != null && !_isEditing) ...[
              IconButton(
                tooltip: 'Edit Workout',
                onPressed: () => setState(() => _isEditing = true),
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedEdit02,
                  size: 20.sp,
                  color: context.colors.onSurface,
                ),
              ),
              IconButton(
                tooltip: 'Delete Workout',
                onPressed: _deleteWorkout,
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedDelete02,
                  size: 20.sp,
                  color: AppColors.error,
                ),
              ),
            ],
            if (_isEditing)
              TextButton(
                onPressed: _saving ? null : _saveEdits,
                child: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Save',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _session == null
            ? const Center(child: Text('Workout not found.'))
            : _buildContent(context, theme, _session!),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ThemeData theme,
    WorkoutSessionEntity session,
  ) {
    final liveStats = WorkoutSummaryCalculator.computeStats(session);

    return ListView(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat('EEEE, MMM d, yyyy • h:mm a')
                    .format(session.startTime),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.app.textSecondary,
                ),
              ),
              SizedBox(height: 12.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _DetailStat(
                    label: 'Duration',
                    value: _formatDuration(session.durationMs),
                  ),
                  _DetailStat(
                    label: 'Volume',
                    value: '${liveStats.totalVolumeKg.toStringAsFixed(0)} kg',
                  ),
                  _DetailStat(
                    label: 'Sets',
                    value: '${liveStats.totalCompletedSets}',
                  ),
                ],
              ),
              if (_isEditing) ...[
                SizedBox(height: 12.h),
                TextField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Workout Notes',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),
              ] else if (session.notes != null &&
                  session.notes!.trim().isNotEmpty) ...[
                SizedBox(height: 10.h),
                Text(
                  session.notes!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: context.app.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: 14.h),
        ...List.generate(session.exerciseList.length, (exIdx) {
          final ex = session.exerciseList[exIdx];
          return Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ex.exerciseName ?? 'Exercise',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (ex.isSkipped)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: context.app.border,
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            'Skipped',
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      if (_isEditing)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            setState(() {
                              session.exerciseList.removeAt(exIdx);
                            });
                          },
                          icon: HugeIcon(
                            icon: HugeIcons.strokeRoundedDelete02,
                            size: 16.sp,
                            color: AppColors.error,
                          ),
                        ),
                    ],
                  ),
                  if (ex.exerciseNote != null &&
                      ex.exerciseNote!.trim().isNotEmpty) ...[
                    SizedBox(height: 4.h),
                    Text(
                      ex.exerciseNote!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.app.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  SizedBox(height: 10.h),
                  if (_isEditing)
                    WorkoutExerciseTable(
                      layout: ExerciseTableLayout.forExerciseType(
                        ex.exerciseType,
                        session: true,
                      ),
                      sets: ex.setValueList,
                      controllerManager: _controllerManager,
                      onAddSet: () {
                        setState(() {
                          ex.setValueList.add(
                            RoutineSetEntity(
                              setCount: ex.setValueList.length + 1,
                              setWeight: 0,
                              setRepsCount: 0,
                              isCompleted: true,
                              completedAt: session.endTime ?? DateTime.now(),
                            ),
                          );
                        });
                      },
                      onSetUpdated: (_) => setState(() {}),
                      onSetToggled: (_) => setState(() {}),
                      onDeleteSet: (s) {
                        setState(() {
                          ex.setValueList.remove(s);
                          for (int i = 0; i < ex.setValueList.length; i++) {
                            ex.setValueList[i].setCount = i + 1;
                          }
                        });
                      },
                    )
                  else
                    ...ex.setValueList.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final s = entry.value;
                      return Padding(
                        padding: EdgeInsets.only(bottom: 6.h),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28.w,
                              child: Text(
                                _setTypeBadge(s.setType, idx + 1),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: s.setType == 'warmup'
                                      ? AppColors.warning
                                      : context.colors.primary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                _formatSetMetrics(ex, s),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (s.rpe != null)
                              Padding(
                                padding: EdgeInsets.only(right: 8.w),
                                child: Text(
                                  'RPE ${s.rpe! % 1 == 0 ? s.rpe!.toInt() : s.rpe}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: context.app.textSecondary,
                                  ),
                                ),
                              ),
                            HugeIcon(
                              icon: s.isCompleted
                                  ? HugeIcons.strokeRoundedCheckmarkCircle02
                                  : HugeIcons.strokeRoundedCircle,
                              size: 16.sp,
                              color: s.isCompleted
                                  ? AppColors.success
                                  : context.app.textSecondary,
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          );
        }),
        if (_isEditing)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _addExerciseToHistory,
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedAdd01,
                size: 18.sp,
                color: context.colors.primary,
              ),
              label: const Text('Add Exercise'),
            ),
          ),
      ],
    );
  }
}

class _DetailStat extends StatelessWidget {
  final String label;
  final String value;

  const _DetailStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: context.app.textSecondary,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
