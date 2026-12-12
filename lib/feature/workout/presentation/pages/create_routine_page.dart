import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_confirm_dialog.dart';
import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_state.dart';
import 'package:liftup/feature/workout/presentation/pages/exercise_page.dart';
import 'package:liftup/core/utils/constants.dart';
import 'package:liftup/core/utils/validators.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/workout/data/models/routine_model.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_event.dart';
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
                  'Select Partner Exercise for Superset',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              ...List.generate(selectedWorkouts.length, (i) {
                if (i == index) return const SizedBox.shrink();
                final candidate = selectedWorkouts[i];
                return ListTile(
                  title: Text(candidate.exerciseName ?? 'Exercise ${i + 1}'),
                  onTap: () => Navigator.pop(sheetCtx, i),
                );
              }),
            ],
          ),
        );
      },
    );

    if (partnerIndex != null && mounted) {
      final maxGroup = selectedWorkouts
          .map((w) => w.supersetGroup ?? 0)
          .fold<int>(0, (a, b) => a > b ? a : b);
      final newGroup = maxGroup + 1;
      setState(() {
        current.supersetGroup = newGroup;
        selectedWorkouts[partnerIndex].supersetGroup = newGroup;
      });
      _markChanged();
    }
  }

  Future<void> _handleCancel() async {
    if (!_hasChanges) {
      Navigator.pop(context);
      return;
    }

    final discard = await AppConfirmDialog.show(
      context,
      title: "Are you sure you want to discard all changes?",
      confirmText: "Discard Changes",
    );

    if (discard && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleCancel();
      },
      child: BlocListener<RoutineBloc, RoutineState>(
        listener: (context, state) {
          if (state is RoutineLoaded) {
            if (_isSaving) {
              if (mounted) {
                setState(() => _isSaving = false);
                Navigator.pop(context);
              }
            }
          } else if (state is RoutineError) {
            if (_isSaving) {
              if (mounted) {
                setState(() => _isSaving = false);
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(state.message)));
              }
            }
          }
        },
        child: AppScaffold(
          appBar: AppBar(
            title: Text(isEditMode ? "Edit Routine" : "Create Routine"),
            centerTitle: true,
            leading: TextButton(
              onPressed: _handleCancel,
              child: const Text("Cancel"),
            ),
            leadingWidth: 90,
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          if (_formKey.currentState!.validate()) {
                            setState(() => _isSaving = true);
                            final routine = RoutineModel(
                              routineId: widget.existingRoutine?.routineId ?? 0,
                              routineName: routineTitle,
                              routineCreatedPersonId: 1,
                              routineScope: Constants.exerciseScopePublic,
                              folderId: widget.existingRoutine?.folderId,
                              routineOrder:
                                  widget.existingRoutine?.routineOrder ?? 0,
                              routineCreatedDate:
                                  widget.existingRoutine?.routineCreatedDate ??
                                  DateTime.now(),
                              workoutList: selectedWorkouts,
                            );

                            if (isEditMode) {
                              context.read<RoutineBloc>().add(
                                UpdateRoutine(routine),
                              );
                            } else {
                              context.read<RoutineBloc>().add(
                                SaveRoutine(routine),
                              );
                            }
                          }
                        },
                  child: _isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(isEditMode ? "Update" : "Save"),
                ),
              ),
            ],
          ),
          body: Padding(
            padding: EdgeInsets.all(20.w),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _routineTitleController,
                    style: context.text.bodyLarge,
                    decoration: InputDecoration(
                      border: UnderlineInputBorder(),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: context.app.border),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: context.colors.primary,
                          width: 2,
                        ),
                      ),
                      hintText: "Routine title",
                      hintStyle: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: context.app.textSecondary,
                      ),

                      contentPadding: EdgeInsets.symmetric(vertical: 22),
                    ),
                    onChanged: (value) {
                      setState(() => routineTitle = value);
                      _markChanged();
                    },
                    validator: Validators.validateNotEmpty,
                  ),

                  SizedBox(height: 30.h),

                  if (selectedWorkouts.isEmpty) ...[
                    Center(
                      child: Column(
                        children: [
                          Image.asset(
                            "assets/images/dumbbell_icon.png",
                            width: 48,
                            color: context.app.textSecondary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "No exercises added yet",
                            style: context.text.bodyMedium?.copyWith(
                              color: context.app.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: ListView.builder(
                        itemCount: selectedWorkouts.length,
                        itemBuilder: (context, index) {
                          final workout = selectedWorkouts[index];
                          final isSuperset = workout.supersetGroup != null;
                          return Container(
                            decoration: isSuperset
                                ? BoxDecoration(
                                    border: Border(
                                      left: BorderSide(
                                        color: context.colors.primary,
                                        width: 3.5,
                                      ),
                                    ),
                                  )
                                : null,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (isSuperset)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      left: 10.w,
                                      top: 6.h,
                                    ),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8.w,
                                        vertical: 2.h,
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
                                          fontWeight: FontWeight.w600,
                                          color: context.colors.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ExerciseCard(
                                  exercise: workout,
                                  onExpand: () {},
                                  trailing: ExercisePopupMenu(
                                    onRemove: () => _removeExercise(index),
                                    onReplace: () async {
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
                                    onReorder: () async {
                                      final result =
                                          await Navigator.push<
                                            List<RoutineExerciseEntity>
                                          >(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  ReorderExercisesPage(
                                                    exercises: selectedWorkouts,
                                                  ),
                                            ),
                                          );

                                      if (result != null) {
                                        setState(
                                          () => selectedWorkouts = result,
                                        );
                                        _markChanged();
                                      }
                                    },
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
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],

                  SizedBox(height: 20.h),
                  Center(
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final result = await Navigator.push(
                            context,
                            PageRouteBuilder(
                              pageBuilder: (_, __, ___) => const ExercisePage(),
                              transitionDuration: Duration.zero,
                              reverseTransitionDuration: Duration.zero,
                            ),
                          );

                          if (result != null &&
                              result is List<ExerciseEntity>) {
                            setState(() {
                              selectedWorkouts.addAll(
                                result.map(
                                  (ex) => RoutineExerciseEntity(
                                    exerciseId: ex.exerciseId,
                                    exerciseName: ex.exerciseName,
                                    exerciseImageUrl: ex.exerciseImageUrl,
                                    exerciseType: ex.exerciseType,
                                    setValueList: [
                                      RoutineSetEntity(
                                        setCount: 1,
                                        setWeight: 0,
                                        setRepsCount: 0,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            });
                            _markChanged();
                          }
                        },
                        icon: Icon(Icons.add, color: Colors.white),
                        label: Text("Add Exercise"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.colors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 20,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.normal,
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
    );
  }
}
