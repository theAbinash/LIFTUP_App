import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/constants.dart';
import 'package:liftup/core/utils/validators.dart';
import 'package:liftup/core/widgets/app_confirm_dialog.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/workout/data/models/routine_model.dart';
import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_event.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_state.dart';
import 'package:liftup/feature/workout/presentation/pages/exercise_page.dart';
import 'package:liftup/feature/workout/presentation/pages/reorder_exercises_page.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/editable_exercise_body.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_card.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_popup_menu.dart';

class CreateRoutinePage extends StatefulWidget {
  final RoutineEntity? existingRoutine;
  const CreateRoutinePage({super.key, this.existingRoutine});

  @override
  State<StatefulWidget> createState() => _CreateRoutinePage();
}

class _CreateRoutinePage extends State<CreateRoutinePage> {
  bool _isSaving = false;
  String routineTitle = "";
  final _routineTitleController = TextEditingController();
  List<RoutineExerciseEntity> selectedWorkouts = [];
  final _formKey = GlobalKey<FormState>();
  bool _hasChanges = false;

  bool get isEditMode => widget.existingRoutine != null;

  int get _totalSetsCount =>
      selectedWorkouts.fold(0, (sum, w) => sum + w.setValueList.length);

  @override
  void initState() {
    super.initState();
    final existing = widget.existingRoutine;
    if (existing != null) {
      routineTitle = existing.routineName;
      _routineTitleController.text = existing.routineName;

      selectedWorkouts = (existing.workoutList ?? [])
          .map(
            (w) => RoutineExerciseEntity(
              workoutId: w.workoutId,
              exerciseId: w.exerciseId,
              exerciseName: w.exerciseName,
              exerciseImageUrl: w.exerciseImageUrl,
              routineID: w.routineID,
              routineName: w.routineName,
              exerciseSeqNo: w.exerciseSeqNo,
              supersetGroup: w.supersetGroup,
              exerciseType: w.exerciseType,
              exerciseNote: w.exerciseNote,
              exerciseRestTime: w.exerciseRestTime,
              restTimerEnabled: w.restTimerEnabled,
              exerciseBodyParts: w.exerciseBodyParts,
              exerciseEquipments: w.exerciseEquipments,
              setValueList: List.of(w.setValueList),
            ),
          )
          .toList();
    }
  }

  @override
  void dispose() {
    _routineTitleController.dispose();
    super.dispose();
  }

  void _markChanged() {
    if (!_hasChanges) setState(() => _hasChanges = true);
  }

  void _removeExercise(int index) {
    setState(() {
      final removedGroup = selectedWorkouts[index].supersetGroup;
      selectedWorkouts.removeAt(index);
      if (removedGroup != null) {
        final remaining = selectedWorkouts
            .where((w) => w.supersetGroup == removedGroup)
            .toList();
        if (remaining.length < 2) {
          for (final w in remaining) {
            w.supersetGroup = null;
          }
        }
      }
    });
    _markChanged();
  }

  Future<void> _handleSupersetAction(int index) async {
    final current = selectedWorkouts[index];
    if (current.supersetGroup != null) {
      final group = current.supersetGroup!;
      setState(() {
        current.supersetGroup = null;
        final remaining = selectedWorkouts
            .where((w) => w.supersetGroup == group)
            .toList();
        if (remaining.length < 2) {
          for (final w in remaining) {
            w.supersetGroup = null;
          }
        }
      });
      _markChanged();
      return;
    }

    if (selectedWorkouts.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least 2 exercises to create a superset.'),
        ),
      );
      return;
    }

    final partnerIndex = await showModalBottomSheet<int>(
      context: context,
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Pair Superset With',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              for (int i = 0; i < selectedWorkouts.length; i++)
                if (i != index)
                  ListTile(
                    title: Text(selectedWorkouts[i].exerciseName ?? 'Exercise'),
                    onTap: () => Navigator.pop(sheetCtx, i),
                  ),
            ],
          ),
        );
      },
    );

    if (partnerIndex != null) {
      final existingGroups = selectedWorkouts
          .map((w) => w.supersetGroup ?? 0)
          .fold<int>(0, (a, b) => a > b ? a : b);
      final nextGroup = existingGroups + 1;
      setState(() {
        selectedWorkouts[index].supersetGroup = nextGroup;
        selectedWorkouts[partnerIndex].supersetGroup = nextGroup;
      });
      _markChanged();
    }
  }

  Future<void> _handleCancel() async {
    FocusScope.of(context).unfocus();
    if (!_hasChanges) {
      Navigator.pop(context);
      return;
    }

    final discard = await AppConfirmDialog.show(
      context,
      title: "Discard all changes?",
      confirmText: "Discard Changes",
    );

    if (discard && mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _saveRoutine() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);
    final personId =
        widget.existingRoutine?.routineCreatedPersonId ??
        (await SessionManager.getUserId()) ??
        1;
    if (!mounted) return;
    final routine = RoutineModel(
      routineId: widget.existingRoutine?.routineId ?? 0,
      routineName: routineTitle.trim(),
      routineCreatedPersonId: personId,
      routineScope: Constants.exerciseScopePublic,
      folderId: widget.existingRoutine?.folderId,
      routineOrder: widget.existingRoutine?.routineOrder ?? 0,
      routineCreatedDate:
          widget.existingRoutine?.routineCreatedDate ?? DateTime.now(),
      workoutList: selectedWorkouts,
    );

    if (isEditMode) {
      context.read<RoutineBloc>().add(UpdateRoutine(routine));
    } else {
      context.read<RoutineBloc>().add(SaveRoutine(routine));
    }
  }

  Future<void> _addExercises() async {
    FocusScope.of(context).unfocus();
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const ExercisePage(),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );

    if (result != null && result is List<ExerciseEntity>) {
      setState(() {
        selectedWorkouts.addAll(
          result.map(
            (ex) => RoutineExerciseEntity(
              exerciseId: ex.exerciseId,
              exerciseName: ex.exerciseName,
              exerciseImageUrl: ex.exerciseImageUrl,
              exerciseType: ex.exerciseType,
              exerciseBodyParts: ex.exerciseBodyParts,
              exerciseEquipments: ex.exerciseEquipments,
              setValueList: [
                RoutineSetEntity(setCount: 1, setWeight: 0, setRepsCount: 0),
              ],
            ),
          ),
        );
      });
      _markChanged();
    }
  }

  Future<void> _openReorder() async {
    FocusScope.of(context).unfocus();
    final result = await Navigator.push<List<RoutineExerciseEntity>>(
      context,
      MaterialPageRoute(
        builder: (_) => ReorderExercisesPage(exercises: selectedWorkouts),
      ),
    );
    if (result != null) {
      setState(() => selectedWorkouts = result);
      _markChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.of(context).padding.top;
    final headerHeight = topPadding + 58.h;
    final bottomBarHeight = MediaQuery.of(context).padding.bottom + 74.h;

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleCancel();
      },
      child: BlocListener<RoutineBloc, RoutineState>(
        listener: (context, state) {
          if (state is RoutineLoaded) {
            if (_isSaving && mounted) {
              setState(() => _isSaving = false);
              Navigator.pop(context);
            }
          } else if (state is RoutineError) {
            if (_isSaving && mounted) {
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
                // Full-bleed scrollable canvas passing freely behind header & footer
                Form(
                  key: _formKey,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      16.w,
                      headerHeight + 12.h,
                      16.w,
                      bottomBarHeight + 18.h,
                    ),
                    children: [
                      // Routine Title Input (scrolls away cleanly)
                      TextFormField(
                        controller: _routineTitleController,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                              color: context.app.border.withValues(alpha: 0.6),
                            ),
                          ),
                          focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                              color: context.colors.primary,
                              width: 1.8,
                            ),
                          ),
                          hintText: "Routine Title",
                          hintStyle: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: context.app.textSecondary.withValues(
                              alpha: 0.55,
                            ),
                          ),
                          contentPadding: EdgeInsets.symmetric(vertical: 10.h),
                        ),
                        onChanged: (value) {
                          setState(() => routineTitle = value);
                          _markChanged();
                        },
                        validator: Validators.validateNotEmpty,
                      ),

                      SizedBox(height: 12.h),

                      // Compact Metadata Strip
                      Row(
                        children: [
                          _MetaPill(
                            icon: HugeIcons.strokeRoundedDumbbell01,
                            label:
                                '${selectedWorkouts.length} ${selectedWorkouts.length == 1 ? 'Exercise' : 'Exercises'}',
                          ),
                          SizedBox(width: 8.w),
                          _MetaPill(
                            icon: HugeIcons.strokeRoundedLayers01,
                            label:
                                '$_totalSetsCount ${_totalSetsCount == 1 ? 'Set' : 'Sets'}',
                          ),
                        ],
                      ),

                      SizedBox(height: 18.h),

                      if (selectedWorkouts.isEmpty)
                        _buildEmptyState(context, theme)
                      else
                        ...List.generate(selectedWorkouts.length, (index) {
                          final workout = selectedWorkouts[index];
                          final isSuperset = workout.supersetGroup != null;

                          return Container(
                            decoration: isSuperset
                                ? BoxDecoration(
                                    border: Border(
                                      left: BorderSide(
                                        color: context.colors.primary,
                                        width: 3,
                                      ),
                                    ),
                                  )
                                : null,
                            padding: isSuperset
                                ? EdgeInsets.only(left: 8.w)
                                : EdgeInsets.zero,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (isSuperset)
                                  Padding(
                                    padding: EdgeInsets.only(bottom: 6.h),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8.w,
                                        vertical: 3.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: context.colors.primary
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(
                                          6.r,
                                        ),
                                      ),
                                      child: Text(
                                        'Superset ${workout.supersetGroup}',
                                        style: TextStyle(
                                          fontSize: 10.sp,
                                          fontWeight: FontWeight.w700,
                                          color: context.colors.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ExerciseCard(
                                  exercise: workout,
                                  onExpand: () {},
                                  trailing: ExercisePopupMenu(
                                    exerciseTitle: workout.exerciseName,
                                    isInSuperset: isSuperset,
                                    onRemove: () => _removeExercise(index),
                                    onReplace: () async {
                                      FocusScope.of(context).unfocus();
                                      final result = await Navigator.push(
                                        context,
                                        PageRouteBuilder(
                                          pageBuilder: (_, __, ___) =>
                                              ExercisePage(
                                                isReplaceMode: true,
                                                excludeExerciseId:
                                                    workout.exerciseId,
                                              ),
                                          transitionDuration: Duration.zero,
                                          reverseTransitionDuration:
                                              Duration.zero,
                                        ),
                                      );

                                      if (result != null &&
                                          result is ExerciseEntity) {
                                        setState(() {
                                          selectedWorkouts[index] =
                                              RoutineExerciseEntity(
                                                exerciseId: result.exerciseId,
                                                exerciseName:
                                                    result.exerciseName,
                                                exerciseImageUrl:
                                                    result.exerciseImageUrl,
                                                exerciseType:
                                                    result.exerciseType,
                                                exerciseBodyParts:
                                                    result.exerciseBodyParts,
                                                exerciseEquipments:
                                                    result.exerciseEquipments,
                                                supersetGroup:
                                                    workout.supersetGroup,
                                                exerciseNote:
                                                    workout.exerciseNote,
                                                exerciseRestTime:
                                                    workout.exerciseRestTime,
                                                restTimerEnabled:
                                                    workout.restTimerEnabled,
                                                setValueList:
                                                    workout.setValueList,
                                              );
                                        });
                                        _markChanged();
                                      }
                                    },
                                    onReorder: _openReorder,
                                    onAddToSuperset: () =>
                                        _handleSupersetAction(index),
                                  ),
                                  child: EditableExerciseBody(
                                    exercise: workout,
                                    onNotesChanged: (value) {
                                      workout.exerciseNote = value;
                                      _markChanged();
                                    },
                                    onRestTimerChanged: (enabled, seconds) {
                                      setState(() {
                                        workout.restTimerEnabled = enabled;
                                        workout.exerciseRestTime = seconds;
                                      });
                                      _markChanged();
                                    },
                                    onAddSet: () {
                                      setState(() {
                                        workout.setValueList.add(
                                          RoutineSetEntity(
                                            setCount:
                                                workout.setValueList.length + 1,
                                            setWeight: 0,
                                            setRepsCount: 0,
                                          ),
                                        );
                                      });
                                      _markChanged();
                                    },
                                    onDeleteSet: (setIndex) {
                                      if (workout.setValueList.length <= 1) {
                                        return;
                                      }
                                      setState(() {
                                        workout.setValueList.removeAt(setIndex);
                                        for (
                                          int i = 0;
                                          i < workout.setValueList.length;
                                          i++
                                        ) {
                                          workout.setValueList[i].setCount =
                                              i + 1;
                                        }
                                      });
                                      _markChanged();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),

                // Floating Translucent Top Header
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Container(
                        padding: EdgeInsets.fromLTRB(
                          12.w,
                          topPadding + 8.h,
                          14.w,
                          10.h,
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
                            TextButton(
                              onPressed: _handleCancel,
                              style: TextButton.styleFrom(
                                foregroundColor: context.app.textSecondary,
                                padding: EdgeInsets.symmetric(horizontal: 8.w),
                              ),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(fontWeight: FontWeight.w500),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isEditMode ? 'Edit Routine' : 'New Routine',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: _isSaving ? null : _saveRoutine,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.colors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: Size(68.w, 34.h),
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
                                  : Text(
                                      isEditMode ? 'Update' : 'Save',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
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

                // Floating Translucent Bottom Bar
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Container(
                        padding: EdgeInsets.fromLTRB(
                          16.w,
                          10.h,
                          16.w,
                          MediaQuery.of(context).padding.bottom + 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: theme.scaffoldBackgroundColor.withValues(
                            alpha: isDark ? 0.80 : 0.86,
                          ),
                          border: Border(
                            top: BorderSide(
                              color: context.app.border.withValues(alpha: 0.45),
                              width: 0.6,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (selectedWorkouts.length > 1) ...[
                              InkWell(
                                onTap: _openReorder,
                                borderRadius: BorderRadius.circular(14.r),
                                child: Container(
                                  height: 44.h,
                                  width: 44.h,
                                  decoration: BoxDecoration(
                                    color: context.app.card,
                                    borderRadius: BorderRadius.circular(14.r),
                                    border: Border.all(
                                      color: context.app.border.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: HugeIcon(
                                    icon: HugeIcons.strokeRoundedArrowUpDown,
                                    size: 18.sp,
                                    color: context.colors.onSurface,
                                  ),
                                ),
                              ),
                              SizedBox(width: 10.w),
                            ],
                            Expanded(
                              child: SizedBox(
                                height: 44.h,
                                child: ElevatedButton.icon(
                                  onPressed: _addExercises,
                                  icon: HugeIcon(
                                    icon: HugeIcons.strokeRoundedAdd01,
                                    size: 18.sp,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    'Add Exercise',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: context.colors.primary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 40.h),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: context.app.border.withValues(alpha: 0.7),
          width: 0.8,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 56.w,
            height: 56.w,
            decoration: BoxDecoration(
              color: context.colors.primary.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: HugeIcon(
              icon: HugeIcons.strokeRoundedDumbbell01,
              size: 26.sp,
              color: context.colors.primary,
            ),
          ),
          SizedBox(height: 14.h),
          Text(
            'No exercises added yet',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            'Tap + Add Exercise below to start building your routine.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.app.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final dynamic icon;
  final String label;

  const _MetaPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: context.app.border.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HugeIcon(icon: icon, size: 13.sp, color: context.app.textSecondary),
          SizedBox(width: 5.w),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.app.textSecondary,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
