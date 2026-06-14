import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../shared/theme/theme_bloc.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/confirmation_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SettingsScreenView();
  }
}

class SettingsScreenView extends StatefulWidget {
  const SettingsScreenView({super.key});

  @override
  State<SettingsScreenView> createState() => _SettingsScreenViewState();
}

class _SettingsScreenViewState extends State<SettingsScreenView> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String _appVersion = '1.0.0';
  String _buildNumber = '1';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = packageInfo.version;
        _buildNumber = packageInfo.buildNumber;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    // Retrieve details from active Supabase auth user
    final user = Supabase.instance.client.auth.currentUser;
    final email = user?.email ?? 'operator@cftcalculator.com';
    final fullName = user?.userMetadata?['full_name'] ?? user?.userMetadata?['name'] ?? user?.email?.split('@').first ?? 'Operator';
    final avatarUrl = user?.userMetadata?['avatar_url'] ?? user?.userMetadata?['picture'];

    return AppScaffold(
      title: 'Settings',
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthUnauthenticated) {
            context.go('/sign-in');
          } else if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.danger,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  // 1. User Profile Details Row Block
                  Card(
                    elevation: 0.0,
                    color: theme.brightness == Brightness.dark
                        ? Colors.white.withOpacity(0.04)
                        : Colors.grey[50],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.0),
                      side: BorderSide(
                        color: theme.brightness == Brightness.dark
                            ? Colors.white12
                            : Colors.black12,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Semantics(
                            label: 'User profile avatar image',
                            child: CircleAvatar(
                              radius: 36,
                              backgroundColor: AppColors.primary.withOpacity(0.1),
                              backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                              child: avatarUrl == null
                                  ? Text(
                                      fullName.substring(0, 1).toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fullName,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  email,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: theme.brightness == Brightness.dark
                                        ? Colors.white60
                                        : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // 2. Preferences & Switches Section
                  Text(
                    'Preferences',
                    style: textTheme.labelLarge?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    elevation: 0.0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: theme.brightness == Brightness.dark
                            ? Colors.white12
                            : Colors.black12,
                      ),
                    ),
                    child: BlocBuilder<ThemeBloc, ThemeState>(
                      builder: (context, state) {
                        final isDark = state.themeMode == ThemeMode.dark;
                        return SwitchListTile(
                          title: const Text(
                            'Dark Mode',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text('Toggle between light and dark visual themes'),
                          value: isDark,
                          activeColor: AppColors.primary,
                          onChanged: (bool value) {
                            final newMode = value ? ThemeMode.dark : ThemeMode.light;
                            context.read<ThemeBloc>().add(ThemeChanged(newMode));
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // 3. Account Actions
                  Text(
                    'Account Actions',
                    style: textTheme.labelLarge?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    elevation: 0.0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: theme.brightness == Brightness.dark
                            ? Colors.white12
                            : Colors.black12,
                      ),
                    ),
                    child: Semantics(
                      button: true,
                      label: 'Sign out of current account',
                      child: ListTile(
                        leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
                        title: const Text(
                          'Sign Out',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.danger,
                          ),
                        ),
                        subtitle: const Text('Safely log out of your Supabase profile'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _triggerSignOutFlow(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 4. Diagnostic App Version Card at the Bottom
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24.0),
              child: Center(
                child: Semantics(
                  label: 'App version number',
                  child: Text(
                    'Version $_appVersion (Build $_buildNumber)',
                    style: textTheme.bodySmall?.copyWith(
                      color: theme.brightness == Brightness.dark
                          ? Colors.white38
                          : Colors.black38,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _triggerSignOutFlow(BuildContext context) async {
    // Show confirmation dialog wrapper
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => const ConfirmationDialog(
        title: 'Sign out?',
        message: 'Any unsynced drafts will remain on this device.',
        confirmLabel: 'Sign out',
        isDangerous: true,
      ),
    );

    if (confirm == true && context.mounted) {
      context.read<AuthBloc>().add(SignOutRequested());
    }
  }
}
