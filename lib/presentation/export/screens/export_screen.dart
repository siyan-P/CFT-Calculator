import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/di/injection_container.dart';
import '../bloc/export_bloc.dart';

class ExportScreen extends StatelessWidget {
  final String sessionId;

  const ExportScreen({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ExportBloc>(
      create: (_) => getIt<ExportBloc>()..add(ExportInitialized(sessionId)),
      child: const ExportScreenView(),
    );
  }
}

class ExportScreenView extends StatefulWidget {
  const ExportScreenView({super.key});

  @override
  State<ExportScreenView> createState() => _ExportScreenViewState();
}

class _ExportScreenViewState extends State<ExportScreenView> {
  final _currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
  bool _saveToHistory = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return BlocConsumer<ExportBloc, ExportState>(
      listener: (context, state) {
        if (state is ExportSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(state.cloudSyncWarning ?? 'Document generated successfully.'),
                ],
              ),
              backgroundColor: state.cloudSyncWarning != null ? AppColors.warning : AppColors.accent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (state is ExportError) {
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
            title: const Text('Export & Share', style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // LOADING Indicator overlays
                if (state is ExportLoading) ...[
                  Card(
                    color: AppColors.primary.withOpacity(0.04),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: AppColors.primary.withOpacity(0.12)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          const SizedBox(height: 8),
                          Text(
                            state.message,
                            style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary),
                          ),
                          const SizedBox(height: 16),
                          const LinearProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                            backgroundColor: AppColors.borderLight,
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 1. Preview summary card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.description_outlined, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Text('Calculation Session Summary', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const Divider(height: 24),
                        // Statistics grid
                        const Text('Draft calculations compiled offline on local device. Ready for invoice creation.'),
                        const SizedBox(height: 16),
                        _buildSummaryMetrics(context),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // 2. Large export buttons side-by-side
                Text('2. Select Export Format', style: textTheme.titleMedium),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ExportOptionCard(
                        icon: Icons.picture_as_pdf_rounded,
                        color: AppColors.danger,
                        label: 'Download PDF',
                        onTap: state is ExportLoading
                            ? null
                            : () {
                                context.read<ExportBloc>().add(
                                      ExportPdfRequested(saveToCloud: _saveToHistory),
                                    );
                              },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ExportOptionCard(
                        icon: Icons.table_chart_rounded,
                        color: AppColors.accent,
                        label: 'Download Excel',
                        onTap: state is ExportLoading
                            ? null
                            : () {
                                context.read<ExportBloc>().add(
                                      ExportExcelRequested(saveToCloud: _saveToHistory),
                                    );
                              },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // 3. Save to history toggle
                SwitchListTile.adaptive(
                  value: _saveToHistory,
                  onChanged: (val) {
                    setState(() {
                      _saveToHistory = val;
                    });
                  },
                  activeColor: AppColors.accent,
                  title: const Text('Save calculations to history list'),
                  subtitle: const Text('Upload calculation metrics and sync backup to Supabase cloud.'),
                  secondary: const Icon(Icons.cloud_queue_rounded, color: AppColors.primary),
                ),

                const SizedBox(height: 20),

                // 4. Success state card
                if (state is ExportSuccess) ...[
                  const Divider(height: 32),
                  Text('3. File Ready for Action', style: textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Card(
                    color: AppColors.accent.withOpacity(0.04),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: AppColors.accent.withOpacity(0.2)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                state.result.pdfFile != null
                                    ? Icons.picture_as_pdf_rounded
                                    : Icons.table_chart_rounded,
                                color: state.result.pdfFile != null ? AppColors.danger : AppColors.accent,
                                size: 36,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      state.result.fileName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      state.result.fileSizeKb,
                                      style: TextStyle(color: AppColors.textSecondaryLight, fontSize: 12.0),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    final file = state.result.pdfFile ?? state.result.excelFile!;
                                    context.read<ExportBloc>().add(ShareRequested(file));
                                  },
                                  icon: const Icon(Icons.share_rounded, size: 16),
                                  label: const Text('Share File'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    // Trigger file sharing which acts as universal cross-platform previewer!
                                    final file = state.result.pdfFile ?? state.result.excelFile!;
                                    context.read<ExportBloc>().add(ShareRequested(file));
                                  },
                                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                  label: const Text('Open File'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.textPrimaryLight,
                                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                                    side: const BorderSide(color: AppColors.borderLight),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryMetrics(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // Hardcoded stubs for preview metrics prior to active loads
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('LOGS COUNT', style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            const SizedBox(height: 4),
            const Text('Completed logs', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.0)),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('ESTIMATED FINAL TOTAL', style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            const SizedBox(height: 4),
            Text(_currencyFormat.format(0.0), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.0, color: AppColors.accent)),
          ],
        ),
      ],
    );
  }
}

class _ExportOptionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback? onTap;

  const _ExportOptionCard({
    required this.icon,
    required this.color,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: onTap == null ? 0.0 : 2.0,
      color: onTap == null ? Colors.grey.withOpacity(0.05) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: onTap == null ? Colors.transparent : AppColors.borderLight),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
          child: Column(
            children: [
              Icon(icon, color: onTap == null ? Colors.grey : color, size: 40),
              const SizedBox(height: 12),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: onTap == null ? Colors.grey : AppColors.textPrimaryLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
