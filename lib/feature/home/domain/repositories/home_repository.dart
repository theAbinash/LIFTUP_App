import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';

abstract class HomeRepository {
  Future<HomeDashboardEntity> getDashboardData();
  Future<void> updateWeeklySettings({
    required int weeklyGoal,
    required int weekStartDay,
  });
  Future<void> logBodyWeight({
    required double weight,
    required String unit,
  });
  Future<void> dismissComebackPrompt();
}
