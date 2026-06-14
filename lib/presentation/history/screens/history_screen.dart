import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/di/injection_container.dart';
import '../../../data/services/export_service.dart';
import '../../../data/local/dao/entry_dao.dart';
import '../../../data/local/dao/pricing_dao.dart';
import '../../../data/local/dao/session_dao.dart';
import '../../../domain/entities/session_summary.dart';
import '../bloc/history_bloc.dart';
import '../widgets/session_card.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HistoryBloc>(
      create: (_) => getIt<HistoryBloc>()..add(HistoryInitialized()),
      child: const HistoryScreenView(),
    );
  }
}

class HistoryScreenView extends StatefulWidget {
  const HistoryScreenView({super.key});

  @override
  State<HistoryScreenView> createState() => _HistoryScreenViewState();
}

class _HistoryScreenViewState extends State<HistoryScreenView> {
  bool _isSearching = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return BlocConsumer<HistoryBloc, HistoryState>(
      listener: (context, state) {
        if (state is HistoryError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: _isSearching
                ? TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: 'Search title or date...',
                      hintStyle: TextStyle(color: Colors.white60),
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: (query) {
                      context.read<HistoryBloc>().add(SearchQueryChanged(query));
                    },
                  )
                : const Text('Session History', style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: Icon(_isSearching ? Icons.close_rounded : Icons.search_rounded),
                onPressed: () {
                  setState(() {
                    if (_isSearching) {
                      _isSearching = false;
                      _searchController.clear();
                      context.read<HistoryBloc>().add(SearchQueryChanged(''));
                    } else {
                      _isSearching = true;
                    }
                  });
                },
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              context.read<HistoryBloc>().add(HistoryInitialized());
            },
            child: Column(
              children: [
                // Cloud Sync subtle banner at the top
                if (state is HistoryLoaded && state.isSyncing) ...[
                  Container(
                    color: AppColors.primary.withOpacity(0.08),
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2.0, valueColor: AlwaysStoppedAnimation(AppColors.primary)),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Syncing ${state.syncCount} local sessions to Supabase...',
                          style: const TextStyle(fontSize: 12.0, fontWeight: FontWeight.w600, color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ],

                Expanded(
                  child: _buildBody(context, state, textTheme),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              // Create new session via entry table screen route (defaults null sessionId -> auto-creates)
              context.push(AppStrings.pathEntry);
            },
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            tooltip: 'Start New Session',
            child: const Icon(Icons.add_rounded, size: 28),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, HistoryState state, TextTheme textTheme) {
    if (state is HistoryInitial || state is HistoryLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is HistoryEmpty) {
      return _buildEmptyState(textTheme);
    }

    if (state is HistoryLoaded) {
      final list = state.filteredSummaries;

      if (list.isEmpty) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'No matching sessions found.',
              style: TextStyle(color: AppColors.textSecondaryLight),
            ),
          ),
        );
      }

      return ListView.builder(
        padding: const EdgeInsets.all(12.0),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final summary = list[index];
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
              _triggerDocumentReExport(context, sum, isPdf: true);
            },
            onReExportExcel: (sum) {
              _triggerDocumentReExport(context, sum, isPdf: false);
            },
            onSyncRequested: (sum) {
              context.read<HistoryBloc>().add(SyncRequested(sum.session.id));
            },
          );
        },
      );
    }

    return const Center(child: Text('Unknown State'));
  }

  Widget _buildEmptyState(TextTheme textTheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.playlist_add_rounded,
              size: 72,
              color: AppColors.primary.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No Sessions Yet',
              style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Start your first timber measurements list to calculate CFT volumes offline.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondaryLight),
            ),
          ],
        ),
      ),
    );
  }

  /// Complete Double-Confirmation Deletion Flow
  void _showDoubleConfirmationDelete(BuildContext context, SessionSummary summary) {
    // Step 1: Bottom Sheet Confirmation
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
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(bottomSheetContext);
                        _handleStep2Delete(context, summary);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Continue'),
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

  void _handleStep2Delete(BuildContext context, SessionSummary summary) async {
    // Step 2: AlertDialog for synced cloud backup deletion
    if (summary.isSynced) {
      final confirmCloudDelete = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Cloud Delete Warning'),
            content: const Text(
              'This session is synced to the cloud. Deleting it here will also permanently remove it from your Supabase history database.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Delete permanently'),
              ),
            ],
          );
        },
      );

      if (confirmCloudDelete == true) {
        if (context.mounted) {
          context.read<HistoryBloc>().add(
                SessionDeleted(summary.session.id, deleteFromCloud: true),
              );
        }
      }
    } else {
      // Local only delete is instant
      context.read<HistoryBloc>().add(
            SessionDeleted(summary.session.id, deleteFromCloud: false),
          );
    }
  }

  void _triggerDocumentReExport(BuildContext context, SessionSummary summary, {required bool isPdf}) async {
    try {
      final sessionDao = SessionDao();
      final entryDao = EntryDao();
      final pricingDao = PricingDao();
      final exportService = getIt<ExportService>();

      final entries = await entryDao.getEntriesBySessionId(summary.session.id);
      final pricing = await pricingDao.getPricingBySessionId(summary.session.id);

      if (pricing == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cannot re-export draft session. Complete pricing step first.'),
              backgroundColor: AppColors.warning,
            ),
          );
        }
        return;
      }

      final file = isPdf
          ? await exportService.generatePdf(summary.session, entries, pricing, 'operator')
          : await exportService.generateExcel(summary.session, entries, pricing);

      await exportService.shareFile(file, 'Timber session re-export: ${file.path.split("/").last}');
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Re-export failed: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }
}
