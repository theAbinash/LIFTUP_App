import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/exercise_repository.dart';
import 'package:liftup/feature/workout/domain/usecases/filter_exercise_usecase.dart';
import 'package:liftup/feature/workout/domain/usecases/get_exercise_usecase.dart';
import 'package:liftup/feature/workout/presentation/bloc/exercise/exercise_event.dart';
import 'package:liftup/feature/workout/presentation/bloc/exercise/exercise_state.dart';

class ExerciseBloc extends Bloc<ExerciseEvent, ExerciseState> {
  final GetExerciseUsecase getExercises;
  final FilterExerciseUsecase filterExercises;
  final ExerciseRepository? exerciseRepository;

  List<ExerciseEntity> _allExercises = [];
  String _lastQuery = '';
  List<String> _lastEquipments = const [];
  List<String> _lastMuscles = const [];
  List<int> _lastTrackingTypes = const [];

  ExerciseBloc(
    this.getExercises,
    this.filterExercises, {
    this.exerciseRepository,
  }) : super(ExerciseInitial()) {
    on<LoadExercises>(_onLoadExercises);
    on<RefreshExercise>(_onRefreshExercise);
    on<FilterExercises>(_onFilterExercises);
    on<ToggleSelection>(_onToggleSelection);
    on<CreateCustomExerciseEvent>(_onCreateCustomExercise);
    on<UpdateCustomExerciseEvent>(_onUpdateCustomExercise);
  }

  Future<void> _onLoadExercises(
    LoadExercises event,
    Emitter<ExerciseState> emit,
  ) async {
    if (_allExercises.isNotEmpty) {
      emit(ExerciseLoaded(exercises: _applyCurrentFilter(), selectedIds: {}));
      return;
    }
    emit(ExerciseLoading());
    try {
      _allExercises = await getExercises();
      emit(ExerciseLoaded(exercises: _applyCurrentFilter(), selectedIds: {}));
    } catch (e) {
      emit(ExerciseError('Exercise fetch failed: ${e.toString()}'));
    }
  }

  Future<void> _onRefreshExercise(
    RefreshExercise event,
    Emitter<ExerciseState> emit,
  ) async {
    emit(ExerciseLoading());
    try {
      _allExercises = await getExercises(forceRefresh: true);
      emit(ExerciseLoaded(exercises: _applyCurrentFilter(), selectedIds: {}));
    } catch (e) {
      emit(ExerciseError('Exercise Refresh failed: ${e.toString()}'));
    }
  }

  void _onFilterExercises(
    FilterExercises event,
    Emitter<ExerciseState> emit,
  ) {
    _lastQuery = event.searchQuery;
    _lastEquipments = event.equipments;
    _lastMuscles = event.muscles;
    _lastTrackingTypes = event.trackingTypes;

    emit(
      ExerciseLoaded(
        exercises: _applyCurrentFilter(),
        selectedIds: state.selectedIds,
      ),
    );
  }

  List<ExerciseEntity> _applyCurrentFilter() {
    return filterExercises(
      _allExercises,
      searchQuery: _lastQuery,
      equipments: _lastEquipments,
      muscles: _lastMuscles,
      trackingTypes: _lastTrackingTypes,
    );
  }

  void _onToggleSelection(
    ToggleSelection event,
    Emitter<ExerciseState> emit,
  ) {
    final current = Set<int>.from(state.selectedIds);
    if (current.contains(event.exerciseId)) {
      current.remove(event.exerciseId);
    } else {
      current.add(event.exerciseId);
    }

    emit(ExerciseLoaded(exercises: state.exercises, selectedIds: current));
  }

  Future<void> _onCreateCustomExercise(
    CreateCustomExerciseEvent event,
    Emitter<ExerciseState> emit,
  ) async {
    final repo = exerciseRepository;
    if (repo == null) return;
    try {
      await repo.createCustomExercise(
        name: event.name,
        equipments: event.equipments,
        primaryMuscles: event.primaryMuscles,
        secondaryMuscles: event.secondaryMuscles,
        trackingType: event.trackingType,
        instructions: event.instructions,
      );
      _allExercises = await getExercises();
      emit(
        ExerciseLoaded(
          exercises: _applyCurrentFilter(),
          selectedIds: state.selectedIds,
        ),
      );
    } catch (e) {
      emit(ExerciseError('Failed to create custom exercise: ${e.toString()}'));
    }
  }

  Future<void> _onUpdateCustomExercise(
    UpdateCustomExerciseEvent event,
    Emitter<ExerciseState> emit,
  ) async {
    final repo = exerciseRepository;
    if (repo == null) return;
    try {
      await repo.updateCustomExercise(event.exercise);
      _allExercises = await getExercises();
      emit(
        ExerciseLoaded(
          exercises: _applyCurrentFilter(),
          selectedIds: state.selectedIds,
        ),
      );
    } catch (e) {
      emit(ExerciseError('Failed to update custom exercise: ${e.toString()}'));
    }
  }
}
