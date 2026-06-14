import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/di/injection_container.dart';
import '../../history/bloc/history_bloc.dart';
import '../../history/widgets/session_card.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/responsive_builder.dart';
import '../../shared/widgets/section_header.dart';
import '../../../domain/entities/session_summary.dart';


class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HistoryBloc>(
      create: (_) => getIt<HistoryBloc>()..add(HistoryInitialized()),
      child: const HomeScreenView(),
    );
  }
}

class HomeScreenView extends StatefulWidget {
  const HomeScreenView({super.key});

  @override
  State<HomeScreenView> createState() => _HomeScreenViewState();
}

class _HomeScreenViewState extends State<HomeScreenView> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    // Retrieve display details from Supabase auth user
    final user = Supabase.instance.client.auth.currentUser;
    final fullName = user?.userMetadata?['full_name'] ?? user?.userMetadata?['name'] ?? user?.email?.split('@').first ?? 'Operator';
    final firstName = fullName.split(' ').first;

    return AppScaffold(
      title: 'Dashboard',
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<HistoryBloc>().add(HistoryInitialized());
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            // 1. Personalized greeting banner
            Semantics(
              header: true,
              child: Text(
                'Hello, $firstName 👋',
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Welcome back. Ready to log timber loads?',
              style: textTheme.bodyMedium?.copyWith(
                color: theme.brightness == Brightness.dark
                    ? Colors.white70
                    : Colors.black54,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 2. Large Action Card for New Calculation Session
            Semantics(
              button: true,
              label: 'Start a new timber calculation session',
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary,
                      AppColors.primary.withRed(180),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      context.push(AppStrings.pathEntry);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Start New Calculation',
                                  style: TextStyle(
                                    fontSize: 20.0,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 8.0),
                                Text(
                                  'Calculate log volumes instantly using the Hoppus Quarter Girth formula.',
                                  style: TextStyle(
                                    fontSize: 14.0,
                                    color: Colors.white.withOpacity(0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16.0),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.add_chart_rounded,
                              size: 32.0,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // 3. Section Header for Recent Sessions
            SectionHeader(
              title: 'Recent Sessions',
              actionLabel: 'View all',
              onActionPressed: () {
                // Since history resides on Tab 1 in StatefulShellRoute
                // We can navigate to /history directly
                context.go('/history');
              },
            ),
            const SizedBox(height: AppSpacing.sm),

            // 4. Loading, Empty, or Loaded lists
            BlocBuilder<HistoryBloc, HistoryState>(
              builder: (context, state) {
                if (state is HistoryInitial || state is HistoryLoading) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40.0),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (state is HistoryEmpty) {
                  return _buildEmptyState(theme);
                }

                if (state is HistoryLoaded) {
                  final list = state.allSummaries;
                  if (list.isEmpty) {
                    return _buildEmptyState(theme);
                  }

                  // Top 5 recent sessions
                  final recentList = list.take(5).toList();

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: recentList.length,
                    itemBuilder: (context, index) {
                      final summary = recentList[index];
                      return SessionCard(
                        summary: summary,
                        onTap: (sum) {
                          if (sum.session.status == 'draft') {
                            context.push('${AppStrings.pathEntry}?sessionId=${sum.session.id}');
                          } else {
                            context.push('${AppStrings.pathReview}/${sum.session.id}');
                          }
                        },
                        onDelete: (sum) {
                          _showDoubleConfirmationDelete(context, sum);
                        },
                        onReExportPdf: (sum) {
                          // Standard event from history
                          context.read<HistoryBloc>().add(HistoryInitialized());
                        },
                        onReExportExcel: (sum) {
                          context.read<HistoryBloc>().add(HistoryInitialized());
                        },
                        onSyncRequested: (sum) {
                          context.read<HistoryBloc>().add(SyncRequested(sum.session.id));
                        },
                      );
                    },
                  );
                }

                if (state is HistoryError) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Center(
                      child: Text(
                        state.message,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      elevation: 0.0,
      color: theme.brightness == Brightness.dark
          ? Colors.white.withOpacity(0.04)
          : Colors.grey[50],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.brightness == Brightness.dark
              ? Colors.white12
              : Colors.black12,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32.0, horizontal: 24.0),
        child: Column(
          children: [
            Icon(
              Icons.playlist_add_rounded,
              size: 48,
              color: AppColors.primary.withOpacity(0.3),
            ),
            const SizedBox(height: 12),
            const Text(
              'No Sessions Yet',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your computed log calculations will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondaryLight, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  void _showDoubleConfirmationDelete(BuildContext context, SessionSummary summary) {
    // Standard bottom sheet delete
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Delete '${summary.session.title}'?",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.0),
              ),
              const SizedBox(height: 8),
              const Text(
                'This will permanently delete all logs measurements, rates subtotals, and calculations for this session.',
                style: TextStyle(color: AppColors.danger),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(bottomSheetContext),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(bottomSheetContext);
                        context.read<HistoryBloc>().add(
                              SessionDeleted(summary.session.id,
                                  deleteFromCloud: summary.isSynced),
                            );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Delete'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
