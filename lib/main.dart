import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants/app_strings.dart';
import 'core/di/injection_container.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'data/remote/supabase/supabase_config.dart';
import 'data/local/database/app_database.dart';
import 'presentation/shared/theme/theme_bloc.dart';
import 'presentation/auth/bloc/auth_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Supabase
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
    debugPrint('Supabase initialized.');
  } catch (e) {
    debugPrint('Supabase initialization deferred: $e');
  }

  // 2. Initialize sqflite Local Database
  try {
    final db = await AppDatabase.instance.database;
    debugPrint('Local database initialized.');
  } catch (e) {
    debugPrint('Local database initialization failed: $e');
  }

  // 3. Configure Dependency Injection
  try {
    configureDependencies();
    debugPrint('Dependency injection container initialized.');
  } catch (e) {
    debugPrint('Dependency injection setup failed: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeBloc>(
          create: (_) => getIt<ThemeBloc>()..add(ThemeInitialized()),
        ),
        BlocProvider<AuthBloc>(
          create: (_) => getIt<AuthBloc>()..add(AuthStarted()),
        ),
      ],
      child: BlocBuilder<ThemeBloc, ThemeState>(
        builder: (context, state) {
          return MaterialApp.router(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: state.themeMode,
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}

