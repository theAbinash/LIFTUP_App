import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/feature/home/data/datasources/home_local_data_source.dart';
import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';
import 'package:liftup/feature/home/domain/repositories/home_repository.dart';

class HomeRepositoryImpl implements HomeRepository {
  final HomeLocalDataSource localDataSource;

  HomeRepositoryImpl({required this.localDataSource});

  @override
  Future<HomeDashboardEntity> getDashboardData() async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    return await localDataSource.getDashboardData(userId);
  }

  @override
  Future<void> updateWeeklySettings({
    required int weeklyGoal,
    required int weekStartDay,
  }) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    await localDataSource.updateWeeklySettings(
      userId: userId,
      weeklyGoal: weeklyGoal,
      weekStartDay: weekStartDay,
    );
  }

  @override
  Future<void> logBodyWeight({
    required double weight,
    required String unit,
  }) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    await localDataSource.logBodyWeight(
      userId: userId,
      weight: weight,
      unit: unit,
    );
  }

  @override
  Future<void> dismissComebackPrompt() async {
    await localDataSource.dismissComebackPrompt();
  }
}
