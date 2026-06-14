import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../presentation/auth/bloc/auth_bloc.dart';
import '../../presentation/auth/screens/sign_in_screen.dart';
import '../../presentation/home/screens/home_screen.dart';
import '../../presentation/history/screens/history_screen.dart';
import '../../presentation/settings/screens/settings_screen.dart';
import '../../presentation/entry/screens/entry_table_screen.dart';
import '../../presentation/review/screens/review_pricing_screen.dart';
import '../../presentation/export/screens/export_screen.dart';
import '../../presentation/shared/screens/error_screen.dart';
import '../../presentation/shared/widgets/app_shell.dart';
import '../../data/local/dao/session_dao.dart';
import '../di/injection_container.dart';

/// Listenable wrapper that converts AuthBloc state stream changes into ChangeNotifier alerts.
class AuthBlocListenable extends ChangeNotifier {
  late final StreamSubscription _subscription;

  AuthBlocListenable(AuthBloc authBloc) {
    _subscription = authBloc.stream.listen((_) {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Standard slide-from-right transition builder (300ms) with accessibility checks.
Page<T> buildPageWithSlideTransition<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.of(context).disableAnimations) {
        return child;
      }
      return SlideTransition(
        position: animation.drive(
          Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).chain(
            CurveTween(curve: Curves.easeOutCubic),
          ),
        ),
        child: child,
      );
    },
    transitionDuration: const Duration(milliseconds: 300),
  );
}

class AppRouter {
  AppRouter._();

  static final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: AuthBlocListenable(getIt<AuthBloc>()),

    // Auth redirection logic & deep-link parameter validation
    redirect: (context, state) async {
      final authBloc = getIt<AuthBloc>();
      final loggedIn = authBloc.state is AuthAuthenticated ||
          authBloc.state is AuthOffline ||
          Supabase.instance.client.auth.currentSession != null;
      final isSignInPath = state.matchedLocation == '/sign-in';

      // 1. Unauthenticated users are routed to Sign In
      if (!loggedIn && !isSignInPath) {
        return '/sign-in';
      }

      // 2. Authenticated users are routed out of Sign In to Home
      if (loggedIn && isSignInPath) {
        return '/home';
      }

      // 3. Deep link validation for session ids
      String? sessionId;
      if (state.matchedLocation == '/entry') {
        sessionId = state.uri.queryParameters['sessionId'];
      } else {
        sessionId = state.pathParameters['id'];
      }

      if (sessionId != null) {
        final sessionDao = SessionDao();
        final session = await sessionDao.getSessionById(sessionId);
        if (session == null) {
          // Invalid session deep link redirect to error fallback screen
          return '/error';
        }
      }

      // Root redirect handler
      // if (path == '/') {
      //   return loggedIn ? '/home' : '/sign-in';
      // }

      return null;
    },

    // Not-found error fallback route
    errorPageBuilder: (context, state) => buildPageWithSlideTransition(
      context: context,
      state: state,
      child: const ErrorScreen(),
    ),

    routes: [
      // Authentication Sign-In Screen
      GoRoute(
        path: '/sign-in',
        name: 'sign_in',
        pageBuilder: (context, state) => buildPageWithSlideTransition(
          context: context,
          state: state,
          child: const SignInScreen(),
        ),
      ),

      // Fallback Custom Error Page Route
      GoRoute(
        path: '/error',
        name: 'error',
        pageBuilder: (context, state) => buildPageWithSlideTransition(
          context: context,
          state: state,
          child: const ErrorScreen(),
        ),
      ),

      // Responsive App Shell Tabs (Home | History | Settings)
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) =>
            buildPageWithSlideTransition(
          context: context,
          state: state,
          child: AppShell(navigationShell: navigationShell),
        ),
        branches: [
          // Tab 0: Home Dashboard
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                pageBuilder: (context, state) => buildPageWithSlideTransition(
                  context: context,
                  state: state,
                  child: const HomeScreen(),
                ),
              ),
            ],
          ),

          // Tab 1: History Logging list
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                name: 'history',
                pageBuilder: (context, state) => buildPageWithSlideTransition(
                  context: context,
                  state: state,
                  child: const HistoryScreen(),
                ),
              ),
            ],
          ),

          // Tab 2: Settings Controls & Diagnostics
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                name: 'settings',
                pageBuilder: (context, state) => buildPageWithSlideTransition(
                  context: context,
                  state: state,
                  child: const SettingsScreen(),
                ),
              ),
            ],
          ),
        ],
      ),

      // Entry log spreadsheet table (New & Edit calculation)
      GoRoute(
        path: '/entry',
        name: 'entry',
        pageBuilder: (context, state) {
          final sessionId = state.uri.queryParameters['sessionId'];
          return buildPageWithSlideTransition(
            context: context,
            state: state,
            child: EntryTableScreen(sessionId: sessionId),
          );
        },
      ),

      // Pricing & Rates review panel
      GoRoute(
        path: '/review/:id',
        name: 'session_review',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          return buildPageWithSlideTransition(
            context: context,
            state: state,
            child: ReviewPricingScreen(sessionId: id),
          );
        },
      ),

      // Export sharing & print preview screen
      GoRoute(
        path: '/export/:id',
        name: 'session_export',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          return buildPageWithSlideTransition(
            context: context,
            state: state,
            child: ExportScreen(sessionId: id),
          );
        },
      ),
    ],
  );
}
