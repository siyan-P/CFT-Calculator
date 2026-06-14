import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/di/injection_container.dart';
import '../../../data/local/dao/session_dao.dart';
import '../bloc/entry_bloc.dart';
import '../widgets/add_row_button.dart';
import '../widgets/entry_table_widget.dart';
import '../widgets/proceed_button.dart';

class EntryTableScreen extends StatelessWidget {
  final String? sessionId;

  const EntryTableScreen({super.key, this.sessionId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<EntryBloc>(
      create: (_) =>
          getIt<EntryBloc>()..add(EntryInitialized(sessionId: sessionId)),
      child: EntryTableScreenView(sessionId: sessionId),
    );
  }
}

class EntryTableScreenView extends StatelessWidget {
  final String? sessionId;
  final GlobalKey<ProceedButtonState> _proceedButtonKey =
      GlobalKey<ProceedButtonState>();

  EntryTableScreenView({super.key, this.sessionId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTablet = MediaQuery.of(context).size.width >= 600;

    return BlocBuilder<EntryBloc, EntryState>(
      builder: (context, state) {
        if (state is EntryInitial || state is EntryLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (state is EntryError) {
          return Scaffold(
            body: Center(
              child: Text(
                state.message,
                style: const TextStyle(color: AppColors.danger),
              ),
            ),
          );
        }

        if (state is EntryLoaded) {
          final entries = state.entries;
          final activeSessionId = state.sessionId;

          // Check if any row contains length or circumference data
          final hasActiveData =
              entries.any((e) => e.lengthFeet > 0 || e.circumferenceInches > 0);

          return PopScope(
            canPop: false, // intercept system back clicks
            onPopInvokedWithResult: (didPop, result) async {
              if (didPop) return;

              if (!hasActiveData) {
                // If there's no data entered at all, pop out cleanly without prompt
                context.go('/home');
                return;
              }

              // Otherwise prompt discard confirmation dialog
              final discard = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Unsaved changes'),
                  content: const Text(
                      'You have unsaved changes. Your draft is saved locally.\n\nDo you want to discard this draft?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Continue editing'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Discard draft'),
                    ),
                  ],
                ),
              );

              if (discard == true) {
                // Cleanly delete draft session from local sqflite
                final sessionDao = SessionDao();
                await sessionDao.deleteSession(activeSessionId);

                if (context.mounted) {
                  context.go('/home');
                }
              }
            },
            child: Scaffold(
              body: CustomScrollView(
                slivers: [
                  // 1. Sticky AppBar Header
                  SliverAppBar(
                    title: const Text(
                      'New Calculation Session',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    pinned: true,
                    floating: true,
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.save_as_rounded),
                        tooltip: 'Save Draft Session',
                        onPressed: () {
                          context.read<EntryBloc>().add(DraftSaved());
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Draft session saved successfully.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  // 2. Table and measurement inputs
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Card(
                        margin: EdgeInsets.zero,
                        elevation: 1.0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                          side: const BorderSide(color: AppColors.borderLight),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12.0, horizontal: 16.0),
                          child: EntryTableWidget(
                            entries: entries,
                            validationErrors: state.validationErrors,
                            isTablet: isTablet,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 3. Outlined add button
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 8.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: AddRowButton(
                          onPressed: () {
                            context.read<EntryBloc>().add(RowAdded());
                          },
                        ),
                      ),
                    ),
                  ),

                  // Padding at the bottom before Proceed Button panel
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 120),
                  ),
                ],
              ),

              // 4. Sticky Bottom Action Panel
              bottomSheet: Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: const Border(
                    top: BorderSide(color: AppColors.borderLight, width: 1.0),
                  ),
                ),
                child: ProceedButton(
                  key: _proceedButtonKey,
                  onPressed: () {
                    print('inside proceed btn 0');
                    context.read<EntryBloc>().add(
                          ValidateProceed(
                            onSuccess: () {
                              print('inside proceed btn 1 $activeSessionId');
                              // Clean proceed mapping -> Route to Step 2 ReviewPricingScreen!
                              context.push(
                                  '${AppStrings.pathReview}/$activeSessionId');
                            },
                            onFailure: () {
                              print('inside proceed btn 2');
                              // Trigger Proceed Button shake animations
                              _proceedButtonKey.currentState?.shake();
                            },
                          ),
                        );
                  },
                ),
              ),
            ),
          );
        }

        return const Scaffold(
          body: Center(child: Text('Unknown State')),
        );
      },
    );
  }
}
