import 'package:get_it/get_it.dart';
import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/database/user_health_local_data_source.dart';
import 'package:liftup/core/errors/error_cubit.dart';
import 'package:liftup/core/services/backup_service.dart';
import 'package:liftup/core/services/firebase_auth_service.dart';
import 'package:liftup/core/services/firestore_service.dart';
import 'package:liftup/core/theme/theme_cubit.dart';
import 'package:liftup/core/utils/constants.dart';
import 'package:liftup/feature/auth/data/datasources/auth_local_data_source.dart';
import 'package:liftup/feature/auth/data/repositories/auth_repository_impl.dart';
import 'package:liftup/feature/auth/domain/repositories/auth_repository.dart';
import 'package:liftup/feature/auth/domain/usecases/login_usercase.dart';
import 'package:liftup/feature/auth/domain/usecases/register_usecase.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_bloc.dart';
import 'package:liftup/feature/home/data/datasources/home_local_data_source.dart';
import 'package:liftup/feature/home/data/repositories/home_repository_impl.dart';
import 'package:liftup/feature/home/domain/repositories/home_repository.dart';
import 'package:liftup/feature/home/presentation/bloc/home_cubit.dart';
import 'package:liftup/feature/onboarding/data/repositories/ai_workout_repository_impl.dart';
import 'package:liftup/feature/onboarding/data/services/ai_workout_service.dart';
import 'package:liftup/feature/onboarding/domain/repositories/ai_workout_repository.dart';
import 'package:liftup/feature/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:liftup/feature/profile/data/datasources/profile_local_data_source.dart';
import 'package:liftup/feature/profile/data/repositories/profile_repository_impl.dart';
import 'package:liftup/feature/profile/domain/repositories/profile_repository.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/workout/data/datasources/local/exercise_local_data_source.dart';
import 'package:liftup/feature/workout/data/datasources/local/routine_local_data_source.dart';
import 'package:liftup/feature/workout/data/datasources/remote/exercise_remote_data_source.dart';
import 'package:liftup/feature/workout/data/repositories/exercise_repository_impl.dart';
import 'package:liftup/feature/workout/data/repositories/routine_repository_impl.dart';
import 'package:liftup/feature/workout/domain/repositories/exercise_repository.dart';
import 'package:liftup/feature/workout/domain/repositories/routine_repository.dart';
import 'package:liftup/feature/workout/domain/usecases/filter_exercise_usecase.dart';
import 'package:liftup/feature/workout/domain/usecases/get_exercise_usecase.dart';
import 'package:liftup/feature/workout/domain/usecases/get_routine_detail_usecase.dart';
import 'package:liftup/feature/workout/domain/usecases/get_routine_usecase.dart';
import 'package:liftup/feature/workout/presentation/bloc/exercise/exercise_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_detail_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Core
  sl.registerLazySingleton<DBHelper>(() => DBHelper());

  final prefs = await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => prefs);

  // Data sources - local
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(dbHelper: sl(), prefs: sl()),
  );
  sl.registerLazySingleton<ExerciseLocalDataSource>(
    () => ExerciseLocalDataSourceImpl(dbHelper: sl()),
  );
  sl.registerLazySingleton<RoutineLocalDataSource>(
    () => RoutineLocalDataSourceImpl(dbHelper: sl()),
  );
  sl.registerLazySingleton<UserHealthLocalDataSource>(
    () => UserHealthLocalDataSource(dbHelper: sl()),
  );
  sl.registerLazySingleton<HomeLocalDataSource>(
    () => HomeLocalDataSourceImpl(
      dbHelper: sl(),
      routineRepository: sl(),
      routineLocalDataSource: sl(),
      healthLocalDataSource: sl(),
    ),
  );

  // Data source - remote
  sl.registerLazySingleton<ExerciseRemoteDataSource>(
    () =>
        ExerciseRemoteDataSourceImpl(client: sl(), baseUrl: Constants.baseUrl),
  );

  // Firebase Services
  sl.registerLazySingleton<FirestoreService>(() => FirestoreService());
  sl.registerLazySingleton<FirebaseAuthService>(
    () => FirebaseAuthService(firestoreService: sl()),
  );
  sl.registerLazySingleton<AiWorkoutService>(
    () => AiWorkoutService(client: sl()),
  );

  // Repositories
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(localDataSource: sl(), firebaseAuthService: sl()),
  );
  sl.registerLazySingleton<ExerciseRepository>(
    () => ExerciseRepositoryImpl(localDataSource: sl(), remoteDataSource: sl()),
  );
  sl.registerLazySingleton<RoutineRepository>(
    () => RoutineRepositoryImpl(localDataSource: sl()),
  );
  sl.registerLazySingleton<HomeRepository>(
    () => HomeRepositoryImpl(localDataSource: sl()),
  );
  sl.registerLazySingleton<AiWorkoutRepository>(
    () => AiWorkoutRepositoryImpl(
      aiService: sl(),
      exerciseRepository: sl(),
      routineRepository: sl(),
    ),
  );

  //Cubits / Blocs
  sl.registerLazySingleton<ErrorCubit>(() => ErrorCubit());
  sl.registerLazySingleton<ThemeCubit>(() => ThemeCubit(sl()));
  sl.registerFactory<HomeCubit>(() => HomeCubit(sl()));
  sl.registerFactory<OnboardingCubit>(() => OnboardingCubit(sl()));
  sl.registerFactory<AuthBloc>(() => AuthBloc(sl()));
  sl.registerFactory<ExerciseBloc>(
    () => ExerciseBloc(sl(), sl(), exerciseRepository: sl()),
  );
  sl.registerFactory<RoutineBloc>(() => RoutineBloc(sl(), sl()));
  sl.registerFactory<RoutineDetailBloc>(() => RoutineDetailBloc(sl(), sl()));

  //usecases
  sl.registerLazySingleton(() => RegisterUseCase(sl()));
  sl.registerLazySingleton(() => LoginUsercase(sl()));
  sl.registerLazySingleton(() => GetExerciseUsecase(sl()));
  sl.registerLazySingleton(() => FilterExerciseUsecase());
  sl.registerLazySingleton(() => GetRoutineUsecase(sl()));
  sl.registerLazySingleton(() => GetRoutineDetailUsecase(sl()));

  // Profile
  sl.registerLazySingleton<ProfileLocalDataSource>(
    () => ProfileLocalDataSourceImpl(
      dbHelper: sl(),
      healthLocalDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(localDataSource: sl()),
  );
  sl.registerFactory(() => ProfileCubit(sl()));
  sl.registerLazySingleton(() => BackupService(dbHelper: sl()));

  // External
  sl.registerLazySingleton(() => http.Client());
}
