import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/core/errors/error_cubit.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/app_theme.dart';
import 'package:liftup/core/theme/theme_cubit.dart';
import 'package:liftup/core/utils/constants.dart';
import 'package:liftup/feature/auth/data/repositories/auth_repository_impl.dart';
import 'package:liftup/firebase_options.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_bloc.dart';
import 'package:liftup/feature/home/presentation/bloc/home_cubit.dart';
import 'package:liftup/feature/home/presentation/pages/home_layout_page.dart';
import 'package:liftup/feature/auth/presentation/pages/login_page.dart';
import 'package:liftup/feature/onboarding/presentation/pages/onboarding_page.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/workout/presentation/bloc/exercise/exercise_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_detail_bloc.dart';
import 'package:path/path.dart' show join;
import 'package:sqflite/sqflite.dart';
import 'injection_container.dart' as di;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (Constants.restDB) {
    await deleteDatabase(join(await getDatabasesPath(), "liftup_app.db"));
    await SessionManager.logout();
  }
  await di.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => di.sl<ErrorCubit>()),
        BlocProvider(
          create: (_) => di.sl.isRegistered<ThemeCubit>()
              ? di.sl<ThemeCubit>()
              : ThemeCubit(di.sl()),
        ),
        BlocProvider(create: (_) => di.sl<AuthBloc>()),
        BlocProvider(create: (_) => di.sl<HomeCubit>()),
        BlocProvider(create: (_) => di.sl<ProfileCubit>()),
        BlocProvider(create: (_) => di.sl<ExerciseBloc>()),
        BlocProvider(create: (_) => di.sl<RoutineBloc>()),
        BlocProvider(create: (_) => di.sl<RoutineDetailBloc>()),
      ],
      child: ScreenUtilInit(
        designSize: const Size(360, 690),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (cpntext, child) {
          return BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              return MaterialApp(
                debugShowCheckedModeBanner: false,
                //supportedLocales: AppLocalizations.supportedLocales,
                //localizationsDelegates: AppLocalizations.localizationsDelegates,
                themeMode: themeMode,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                home: const SplashScreen(),
              );
            },
          );
        },
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      await SessionManager.saveUserId(
        AuthRepositoryImpl.localIdFromUid(firebaseUser.uid),
      );
    }
    int? userId = await SessionManager.getUserId();
    if (!mounted) return;

    if (userId != null) {
      final onboarded = await SessionManager.hasCompletedOnboarding();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              onboarded ? const HomeLayoutPage() : const OnboardingPage(),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.fitness_center,
              color: Theme.of(context).colorScheme.onSurface,
              size: 80,
            ),
            SizedBox(height: 20.h),
            Text("LFTUP", style: Theme.of(context).textTheme.headlineMedium),
            SizedBox(height: 30.h),
            CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}
