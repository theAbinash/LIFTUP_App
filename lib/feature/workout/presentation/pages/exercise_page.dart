import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/core/theme/app_radius.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/constants.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';
import 'package:liftup/feature/workout/presentation/bloc/exercise/exercise_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/exercise/exercise_event.dart';
import 'package:liftup/feature/workout/presentation/bloc/exercise/exercise_state.dart';

class ExercisePage extends StatefulWidget {
  final bool isReplaceMode;
  final int? excludeExerciseId;

  const ExercisePage({
    super.key,
    this.isReplaceMode = false,
    this.excludeExerciseId,
  });

  @override
  State<ExercisePage> createState() => _ExercisePage();
}

class _ExercisePage extends State<ExercisePage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  List<String> selectedEquipments = [];
  List<String> selectedMuscles = [];
  List<int> selectedTrackingTypes = [];

  final List<String> allEquipments = const [
    'Barbell',
    'Dumbbell',
    'Machine',
    'Cable',
    'Body Weight',
    'Kettlebell',
    'Resistance Band',
    'Other',
  ];

  final List<String> allMuscles = const [
    'Chest',
    'Back',
    'Legs',
    'Shoulders',
    'Biceps',
    'Triceps',
    'Arms',
    'Core',
    'Glutes',
    'Cardio',
  ];

  static const Map<int, String> trackingTypeLabels = {
    Constants.exerciseTypeWithWeightAndReps: 'Weight & Reps',
    Constants.exerciseTypeWithReps: 'Reps Only',
    Constants.exerciseTypeWithDurationOnly: 'Duration',
    Constants.exerciseTypeWithDistanceOnly: 'Distance',
    Constants.exerciseTypeWithWeightAndDuration: 'Weight & Duration',
    Constants.exerciseTypeWithDistanceAndWeight: 'Distance & Weight',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          _searchFocusNode.requestFocus();
        }
      });
    });
    context.read<ExerciseBloc>().add(LoadExercises());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _applyFilters() {
    context.read<ExerciseBloc>().add(
      FilterExercises(
        searchQuery: _searchController.text,
        equipments: selectedEquipments,
        muscles: selectedMuscles,
        trackingTypes: selectedTrackingTypes,
      ),
    );
  }

  void _clearAllFilters() {
    setState(() {
      _searchController.clear();
      selectedEquipments.clear();
      selectedMuscles.clear();
      selectedTrackingTypes.clear();
    });
    _applyFilters();
  }

  bool get _hasActiveFilters =>
      _searchController.text.isNotEmpty ||
      selectedEquipments.isNotEmpty ||
      selectedMuscles.isNotEmpty ||
      selectedTrackingTypes.isNotEmpty;

  void _showFiltersheet({required int type}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg.r),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final title = switch (type) {
              1 => 'Equipment',
              2 => 'Muscle Group',
              _ => 'Tracking Type',
            };

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: context.app.border,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        TextButton(
                          onPressed: () {
                            setSheetState(() {
                              if (type == 1) selectedEquipments.clear();
                              if (type == 2) selectedMuscles.clear();
                              if (type == 3) selectedTrackingTypes.clear();
                            });
                            setState(() {});
                            _applyFilters();
                          },
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                    Divider(color: context.app.border),
                    SizedBox(height: 8.h),
                    if (type == 1 || type == 2)
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 8.h,
                        children: (type == 1 ? allEquipments : allMuscles).map((
                          item,
                        ) {
                          final list = type == 1
                              ? selectedEquipments
                              : selectedMuscles;
                          final isSelected = list.contains(item);
                          return FilterChip(
                            label: Text(item),
                            selected: isSelected,
                            selectedColor: context.colors.primary.withValues(
                              alpha: 0.18,
                            ),
                            checkmarkColor: context.colors.primary,
                            onSelected: (val) {
                              setSheetState(() {
                                if (val) {
                                  list.add(item);
                                } else {
                                  list.remove(item);
                                }
                              });
                              setState(() {});
                              _applyFilters();
                            },
                          );
                        }).toList(),
                      )
                    else
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 8.h,
                        children: trackingTypeLabels.entries.map((entry) {
                          final isSelected = selectedTrackingTypes.contains(
                            entry.key,
                          );
                          return FilterChip(
                            label: Text(entry.value),
                            selected: isSelected,
                            selectedColor: context.colors.primary.withValues(
                              alpha: 0.18,
                            ),
                            checkmarkColor: context.colors.primary,
                            onSelected: (val) {
                              setSheetState(() {
                                if (val) {
                                  selectedTrackingTypes.add(entry.key);
                                } else {
                                  selectedTrackingTypes.remove(entry.key);
                                }
                              });
                              setState(() {});
                              _applyFilters();
                            },
                          );
                        }).toList(),
                      ),
                    SizedBox(height: 16.h),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        child: const Text('Done'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showCustomExerciseSheet({ExerciseEntity? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.exerciseName ?? '');
    final instrCtrl = TextEditingController(
      text: existing?.exerciseInstructions ?? '',
    );
    String primaryMuscle = (existing?.exerciseBodyParts.isNotEmpty ?? false)
        ? existing!.exerciseBodyParts.first
        : allMuscles.first;
    final secondaryMuscles = <String>[];
    String equipment = (existing?.exerciseEquipments.isNotEmpty ?? false)
        ? existing!.exerciseEquipments.first
        : allEquipments.first;
    int trackingType =
        existing?.exerciseType ?? Constants.exerciseTypeWithWeightAndReps;

    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg.r),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16.w,
                14.h,
                16.w,
                MediaQuery.of(context).viewInsets.bottom + 16.h,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        existing == null
                            ? 'Create Custom Exercise'
                            : 'Edit Custom Exercise',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 14.h),
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Exercise Name',
                          hintText: 'e.g., Incline Smith Press',
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      SizedBox(height: 12.h),
                      DropdownButtonFormField<String>(
                        initialValue: allMuscles.contains(primaryMuscle)
                            ? primaryMuscle
                            : allMuscles.first,
                        decoration: const InputDecoration(
                          labelText: 'Primary Muscle',
                        ),
                        items: allMuscles
                            .map(
                              (m) => DropdownMenuItem(value: m, child: Text(m)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setSheetState(() => primaryMuscle = v);
                          }
                        },
                      ),
                      SizedBox(height: 12.h),
                      DropdownButtonFormField<String>(
                        initialValue: allEquipments.contains(equipment)
                            ? equipment
                            : allEquipments.first,
                        decoration: const InputDecoration(
                          labelText: 'Equipment',
                        ),
                        items: allEquipments
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setSheetState(() => equipment = v);
                          }
                        },
                      ),
                      SizedBox(height: 12.h),
                      DropdownButtonFormField<int>(
                        initialValue: trackingTypeLabels.containsKey(trackingType)
                            ? trackingType
                            : Constants.exerciseTypeWithWeightAndReps,
                        decoration: const InputDecoration(
                          labelText: 'Tracking Type',
                        ),
                        items: trackingTypeLabels.entries
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(e.value),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setSheetState(() => trackingType = v);
                          }
                        },
                      ),
                      SizedBox(height: 12.h),
                      TextFormField(
                        controller: instrCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Instructions (optional)',
                          hintText: 'Form cues or setup notes',
                        ),
                      ),
                      SizedBox(height: 18.h),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            if (!formKey.currentState!.validate()) return;
                            final bloc = this.context.read<ExerciseBloc>();
                            if (existing == null) {
                              bloc.add(
                                CreateCustomExerciseEvent(
                                  name: nameCtrl.text.trim(),
                                  equipments: [equipment],
                                  primaryMuscles: [primaryMuscle],
                                  secondaryMuscles: secondaryMuscles,
                                  trackingType: trackingType,
                                  instructions: instrCtrl.text.trim().isEmpty
                                      ? null
                                      : instrCtrl.text.trim(),
                                ),
                              );
                            } else {
                              bloc.add(
                                UpdateCustomExerciseEvent(
                                  ExerciseEntity(
                                    exerciseId: existing.exerciseId,
                                    exerciseName: nameCtrl.text.trim(),
                                    exerciseImageUrl: existing.exerciseImageUrl,
                                    exerciseEquipments: [equipment],
                                    exerciseBodyParts: [primaryMuscle],
                                    exerciseType: trackingType,
                                    exerciseInstructions:
                                        instrCtrl.text.trim().isEmpty
                                        ? null
                                        : instrCtrl.text.trim(),
                                    isCustom: true,
                                  ),
                                ),
                              );
                            }
                            Navigator.pop(sheetContext);
                          },
                          child: Text(
                            existing == null
                                ? 'Create Exercise'
                                : 'Save Changes',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    instrCtrl.dispose();
  }

  void _finishSelection(Set<int> selectedIds, List<ExerciseEntity> exercise) {
    final selectedNames = exercise
        .where((ex) => selectedIds.contains(ex.exerciseId))
        .toList();

    Navigator.pop(context, selectedNames);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(widget.isReplaceMode ? 'Replace Exercise' : 'Add Exercise'),
        actions: [
          TextButton.icon(
            onPressed: () => _showCustomExerciseSheet(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Custom'),
          ),
        ],
      ),
      body: BlocBuilder<ExerciseBloc, ExerciseState>(
        builder: (context, state) {
          if (state is ExerciseLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is ExerciseLoaded) {
            final exercises = state.exercises
                .where((ex) => ex.exerciseId != widget.excludeExerciseId)
                .toList();
            final selectedIds = state.selectedIds;

            return RefreshIndicator(
              onRefresh: () async {
                context.read<ExerciseBloc>().add(RefreshExercise());
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 10.h),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      autofocus: true,
                      style: Theme.of(context).textTheme.bodyLarge,
                      decoration: InputDecoration(
                        prefixIcon: Icon(
                          Icons.search,
                          size: 20,
                          color: context.app.textSecondary,
                        ),
                        hintStyle: TextStyle(color: context.app.textSecondary),
                        hintText: 'Search exercise...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8.r),
                          borderSide: BorderSide(color: context.app.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8.r),
                          borderSide: BorderSide(color: context.colors.primary),
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 12,
                        ),
                      ),
                      onChanged: (_) => _applyFilters(),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Row(
                      children: [
                        _FilterPillButton(
                          label: selectedEquipments.isEmpty
                              ? 'Equipment'
                              : 'Equipment (${selectedEquipments.length})',
                          isActive: selectedEquipments.isNotEmpty,
                          onTap: () => _showFiltersheet(type: 1),
                        ),
                        SizedBox(width: 8.w),
                        _FilterPillButton(
                          label: selectedMuscles.isEmpty
                              ? 'Muscles'
                              : 'Muscles (${selectedMuscles.length})',
                          isActive: selectedMuscles.isNotEmpty,
                          onTap: () => _showFiltersheet(type: 2),
                        ),
                        SizedBox(width: 8.w),
                        _FilterPillButton(
                          label: selectedTrackingTypes.isEmpty
                              ? 'Tracking Type'
                              : 'Type (${selectedTrackingTypes.length})',
                          isActive: selectedTrackingTypes.isNotEmpty,
                          onTap: () => _showFiltersheet(type: 3),
                        ),
                        if (_hasActiveFilters) ...[
                          SizedBox(width: 8.w),
                          ActionChip(
                            label: const Text('Clear'),
                            onPressed: _clearAllFilters,
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Text(
                      'All Exercises (${exercises.length})',
                      style: TextStyle(color: context.app.textSecondary),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Expanded(
                    child: exercises.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                height: 220.h,
                                child: Center(
                                  child: Text(
                                    'No matching exercises found',
                                    style: TextStyle(
                                      color: context.app.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            itemCount: exercises.length,
                            separatorBuilder: (_, __) =>
                                Divider(color: context.app.border, height: 1),
                            itemBuilder: (context, index) {
                              final ex = exercises[index];
                              final isSelected = selectedIds.contains(
                                ex.exerciseId,
                              );

                              return GestureDetector(
                                onTap: () {
                                  if (widget.isReplaceMode) {
                                    Navigator.pop(context, ex);
                                    return;
                                  }
                                  context.read<ExerciseBloc>().add(
                                    ToggleSelection(ex.exerciseId),
                                  );
                                },
                                child: Container(
                                  margin: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 4.h,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: isSelected
                                          ? context.colors.primary
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      radius: 26,
                                      backgroundImage:
                                          ex.exerciseImageUrl.isNotEmpty
                                          ? NetworkImage(ex.exerciseImageUrl)
                                          : null,
                                      backgroundColor: Theme.of(
                                        context,
                                      ).colorScheme.surfaceContainerHighest,
                                      onBackgroundImageError:
                                          ex.exerciseImageUrl.isNotEmpty
                                          ? (_, __) {}
                                          : null,
                                      child: ex.exerciseImageUrl.isEmpty
                                          ? const Icon(Icons.fitness_center)
                                          : null,
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            ex.exerciseName,
                                            style: TextStyle(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.onSurface,
                                              fontSize: 14.sp,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        if (ex.isCustom)
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 6.w,
                                              vertical: 2.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: context.colors.primary
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(6.r),
                                            ),
                                            child: Text(
                                              'Custom',
                                              style: TextStyle(
                                                fontSize: 10.sp,
                                                color: context.colors.primary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    subtitle: Text(
                                      [
                                        if (ex.exerciseBodyParts.isNotEmpty)
                                          ex.exerciseBodyParts.join(', '),
                                        if (ex.exerciseEquipments.isNotEmpty)
                                          ex.exerciseEquipments.join(', '),
                                      ].join(' · '),
                                      style: TextStyle(
                                        color: context.app.textSecondary,
                                        fontSize: 11.sp,
                                      ),
                                    ),
                                    trailing: ex.isCustom
                                        ? IconButton(
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 18,
                                            ),
                                            onPressed: () =>
                                                _showCustomExerciseSheet(
                                                  existing: ex,
                                                ),
                                          )
                                        : null,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          } else if (state is ExerciseError) {
            return Center(child: Text(state.message));
          }

          return const SizedBox.shrink();
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: widget.isReplaceMode
          ? null
          : BlocBuilder<ExerciseBloc, ExerciseState>(
              builder: (context, state) {
                return AnimatedSlide(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  offset: state.selectedIds.isNotEmpty
                      ? Offset.zero
                      : const Offset(0, 2),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: state.selectedIds.isNotEmpty ? 1 : 0,
                    child:
                        (state is ExerciseLoaded &&
                            state.selectedIds.isNotEmpty)
                        ? SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () {
                                    _finishSelection(
                                      state.selectedIds,
                                      state.exercises,
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    minimumSize: const Size(
                                      double.infinity,
                                      40,
                                    ),
                                  ),
                                  child: Text(
                                    'Add ${state.selectedIds.length} Exercise(s)',
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                );
              },
            ),
    );
  }
}

class _FilterPillButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _FilterPillButton({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: isActive
            ? context.colors.primary.withValues(alpha: 0.14)
            : context.app.card,
        foregroundColor: isActive
            ? context.colors.primary
            : context.colors.onSurface,
        side: BorderSide(
          color: isActive ? context.colors.primary : context.app.border,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
      ),
      child: Text(label, style: TextStyle(fontSize: 12.sp)),
    );
  }
}
