import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liftup/feature/home/domain/repositories/home_repository.dart';
import 'package:liftup/feature/home/presentation/bloc/home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final HomeRepository repository;

  HomeCubit(this.repository) : super(HomeInitial());

  Future<void> loadDashboard() async {
    if (state is! HomeLoaded) {
      emit(HomeLoading());
    }
    try {
      final data = await repository.getDashboardData();
      emit(HomeLoaded(data));
    } catch (e) {
      emit(HomeError(e.toString()));
    }
  }

  Future<void> updateWeeklySettings({
    required int weeklyGoal,
    required int weekStartDay,
  }) async {
    await repository.updateWeeklySettings(
      weeklyGoal: weeklyGoal,
      weekStartDay: weekStartDay,
    );
    await loadDashboard();
  }

  Future<void> logBodyWeight({
    required double weight,
    required String unit,
  }) async {
    await repository.logBodyWeight(weight: weight, unit: unit);
    await loadDashboard();
  }

  Future<void> dismissComebackPrompt() async {
    await repository.dismissComebackPrompt();
    await loadDashboard();
  }
}
