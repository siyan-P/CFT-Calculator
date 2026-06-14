import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/empty_state_widget.dart';

class ErrorScreen extends StatelessWidget {
  const ErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Error',
      body: EmptyStateWidget(
        icon: Icons.error_outline_rounded,
        headline: 'Page Not Found',
        subtext: 'The page you are looking for does not exist or has been moved.',
        actionLabel: 'Go to Home',
        onActionPressed: () {
          context.go('/home');
        },
      ),
    );
  }
}
