import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/utils/class_classifier.dart';
import '../../../data/local/models/local_entry_model.dart';
import '../bloc/review_bloc.dart';

class ReviewPricingScreen extends StatelessWidget {
  final String sessionId;

  const ReviewPricingScreen({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ReviewBloc>(
      create: (_) => getIt<ReviewBloc>()..add(ReviewInitialized(sessionId)),
      child: ReviewPricingScreenView(sessionId: sessionId),
    );
  }
}

class ReviewPricingScreenView extends StatefulWidget {
  final String sessionId;

  const ReviewPricingScreenView({super.key, required this.sessionId});

  @override
  State<ReviewPricingScreenView> createState() => _ReviewPricingScreenViewState();
}

class _ReviewPricingScreenViewState extends State<ReviewPricingScreenView> {
  final _currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
  final _rateControllers = <LogClass, TextEditingController>{};
  final _deductionController = TextEditingController();
  final _commentController = TextEditingController();

  @override
  void dispose() {
    for (final controller in _rateControllers.values) {
      controller.dispose();
    }
    _deductionController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  TextEditingController _getRateController(LogClass lc, double initialValue) {
    if (!_rateControllers.containsKey(lc)) {
      final text = initialValue > 0 ? initialValue.toString() : '';
      _rateControllers[lc] = TextEditingController(text: text);
    }
    return _rateControllers[lc]!;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return BlocConsumer<ReviewBloc, ReviewState>(
      listener: (context, state) {
        if (state is ReviewLoaded) {
          // Initialize deduction and comment controllers if empty and loading first time
          if (_deductionController.text.isEmpty && state.data.deductionAmount > 0) {
            _deductionController.text = state.data.deductionAmount.toString();
          }
          if (_commentController.text.isEmpty && state.data.deductionComment != null) {
            _commentController.text = state.data.deductionComment!;
          }
        }
      },
      builder: (context, state) {
        if (state is ReviewInitial || state is ReviewLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (state is ReviewError) {
          return Scaffold(
            body: Center(
              child: Text(
                state.message,
                style: const TextStyle(color: AppColors.danger),
              ),
            ),
          );
        }

        if (state is ReviewLoaded) {
          final data = state.data;
          final grouped = data.groupedEntries;
          final rates = data.rates;
          final subtotals = data.subtotals;

          // Ordered classes list
          final classesList = [
            LogClass.classA,
            LogClass.classB,
            LogClass.secondClass,
            LogClass.thirdClass,
            LogClass.unclassified,
          ].where((lc) => grouped.containsKey(lc)).toList();

          final hasPricingWarning = state.warningMessage != null;

          return Scaffold(
            appBar: AppBar(
              title: const Text('Review & Pricing', style: TextStyle(fontWeight: FontWeight.bold)),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // SECTION 1 — Class Summary Cards (collapsible)
                  Text('1. Logs Classification Review', style: textTheme.titleMedium),
                  const SizedBox(height: 12),
                  ...classesList.map((lc) {
                    final entriesList = grouped[lc]!;
                    final sumCFT = entriesList.fold(0.0, (double sum, LocalEntryModel item) => sum + item.cft);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12.0),
                      child: ExpansionTile(
                        initiallyExpanded: lc == LogClass.classA,
                        leading: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(color: lc.badgeColor, shape: BoxShape.circle),
                        ),
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lc.displayName,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '${entriesList.length} logs | ${sumCFT.toStringAsFixed(2)} CFT',
                              style: TextStyle(
                                fontSize: 13.0,
                                color: AppColors.textSecondaryLight,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            child: _buildEntriesSubTable(entriesList),
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 16),

                  // SECTION 2 — Rate Entry
                  Text('2. Configure CFT Rates', style: textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...classesList.where((lc) => lc != LogClass.unclassified).map((lc) {
                            final controller = _getRateController(lc, rates[lc] ?? 0.0);
                            final sumCFT = grouped[lc]!.fold(0.0, (double sum, LocalEntryModel item) => sum + item.cft);
                            final subtotal = subtotals[lc] ?? 0.0;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: Row(
                                children: [
                                  Container(
                                    width: 100,
                                    padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                                    decoration: BoxDecoration(
                                      color: lc.badgeColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: lc.badgeColor.withOpacity(0.2)),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      lc.displayName,
                                      style: TextStyle(
                                        color: lc.badgeColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 3,
                                    child: TextField(
                                      controller: controller,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      onChanged: (val) {
                                        final rateVal = double.tryParse(val) ?? 0.0;
                                        context.read<ReviewBloc>().add(RateUpdated(lc, rateVal));
                                      },
                                      decoration: const InputDecoration(
                                        prefixText: '₹ ',
                                        labelText: 'Rate per CFT',
                                        contentPadding: EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      '=  ${_currencyFormat.format(subtotal)}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.0),
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),

                          // Apply same rate button
                          OutlinedButton.icon(
                            onPressed: () {
                              _showApplyAllDialog(context);
                            },
                            icon: const Icon(Icons.copy_all_rounded, size: 18),
                            label: const Text('Apply same rate to all classes'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // SECTION 3 — Totals
                  Text('3. Deduction & Totals Card', style: textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Card(
                    color: hasPricingWarning ? AppColors.danger.withOpacity(0.04) : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      side: BorderSide(
                        color: hasPricingWarning ? AppColors.danger : AppColors.borderLight,
                        width: hasPricingWarning ? 1.5 : 1.0,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...classesList.map((lc) {
                            final subtotal = subtotals[lc] ?? 0.0;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('${lc.displayName} subtotal:'),
                                  Text(
                                    _currencyFormat.format(subtotal),
                                    style: const TextStyle(fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Calculated Subtotal:', style: TextStyle(fontWeight: FontWeight.w600)),
                              Text(
                                _currencyFormat.format(data.totalAmount),
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Optional Deduction Inputs
                          TextField(
                            controller: _deductionController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (val) {
                              final doubleVal = double.tryParse(val) ?? 0.0;
                              context.read<ReviewBloc>().add(DeductionUpdated(doubleVal));
                            },
                            decoration: const InputDecoration(
                              prefixText: '₹ ',
                              labelText: 'Optional Deduction Amount (₹)',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _commentController,
                            maxLines: 2,
                            maxLength: 200,
                            onChanged: (val) {
                              context.read<ReviewBloc>().add(CommentUpdated(val));
                            },
                            decoration: const InputDecoration(
                              labelText: 'Deduction Remarks / Reason',
                              alignLabelWithHint: true,
                            ),
                          ),

                          const Divider(height: 24),

                          // FINAL TOTAL Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'FINAL TOTAL:',
                                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                _currencyFormat.format(data.finalTotal),
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: hasPricingWarning ? AppColors.danger : AppColors.accent,
                                ),
                              ),
                            ],
                          ),

                          if (hasPricingWarning) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 16),
                                const SizedBox(width: 8),
                                Text(
                                  state.warningMessage!,
                                  style: const TextStyle(color: AppColors.danger, fontSize: 12.0, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Bottom padding
                  const SizedBox(height: 90),
                ],
              ),
            ),
            bottomSheet: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                border: const Border(top: BorderSide(color: AppColors.borderLight, width: 1.0)),
              ),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      // Navigate back to measurements sheet
                      context.pop();
                    },
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Back to entries'),
                  ),
                  const Spacer(),
                  Tooltip(
                    message: hasPricingWarning ? 'Deduction cannot exceed total' : 'Export and Submit Session',
                    child: ElevatedButton(
                      onPressed: hasPricingWarning
                          ? null
                          : () {
                              context.read<ReviewBloc>().add(ReviewSubmitted());
                              // Go to ExportScreen
                              context.push('${AppStrings.pathExport}/${widget.sessionId}');
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                      ),
                      child: const Row(
                        children: [
                          Text('Export & Save'),
                          SizedBox(width: 8),
                          Icon(Icons.check_circle_outline_rounded, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return const Scaffold(body: Center(child: Text('Unknown state')));
      },
    );
  }

  Widget _buildEntriesSubTable(List<LocalEntryModel> entries) {
    return Table(
      border: TableBorder.all(color: AppColors.borderLight, width: 0.8, borderRadius: BorderRadius.circular(4)),
      columnWidths: const {
        0: FixedColumnWidth(40.0),
        1: FlexColumnWidth(),
        2: FlexColumnWidth(),
        3: FlexColumnWidth(),
      },
      children: [
        const TableRow(
          decoration: BoxDecoration(color: AppColors.backgroundLight),
          children: [
            TableCell(child: Padding(padding: EdgeInsets.all(6.0), child: Text('#', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center))),
            TableCell(child: Padding(padding: EdgeInsets.all(6.0), child: Text('Length (ft)', style: TextStyle(fontWeight: FontWeight.bold)))),
            TableCell(child: Padding(padding: EdgeInsets.all(6.0), child: Text('Circum (in)', style: TextStyle(fontWeight: FontWeight.bold)))),
            TableCell(child: Padding(padding: EdgeInsets.all(6.0), child: Text('CFT', style: TextStyle(fontWeight: FontWeight.bold)))),
          ],
        ),
        ...entries.map((entry) => TableRow(
              children: [
                TableCell(child: Padding(padding: const EdgeInsets.all(6.0), child: Text('${entry.rowNumber}', textAlign: TextAlign.center))),
                TableCell(child: Padding(padding: const EdgeInsets.all(6.0), child: Text('${entry.lengthFeet}'))),
                TableCell(child: Padding(padding: const EdgeInsets.all(6.0), child: Text('${entry.circumferenceInches}'))),
                TableCell(child: Padding(padding: const EdgeInsets.all(6.0), child: Text(entry.cft.toStringAsFixed(4)))),
              ],
            )),
      ],
    );
  }

  void _showApplyAllDialog(BuildContext context) {
    final tempController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Apply Rate to All'),
          content: TextField(
            controller: tempController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              prefixText: '₹ ',
              labelText: 'Enter Rate per CFT',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final rate = double.tryParse(tempController.text) ?? 0.0;
                context.read<ReviewBloc>().add(ApplyRateToAll(rate));

                // Force update UI controllers values
                for (final controller in _rateControllers.values) {
                  controller.text = tempController.text;
                }

                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Rate ${_currencyFormat.format(rate)} applied to all classes'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );
  }
}
