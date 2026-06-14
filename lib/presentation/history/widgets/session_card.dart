import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/session_summary.dart';
import '../../../core/utils/class_classifier.dart';

class SessionCard extends StatelessWidget {
  final SessionSummary summary;
  final ValueChanged<SessionSummary> onTap;
  final ValueChanged<SessionSummary> onDelete;
  final ValueChanged<SessionSummary> onReExportPdf;
  final ValueChanged<SessionSummary> onReExportExcel;
  final ValueChanged<SessionSummary> onSyncRequested;

  const SessionCard({
    super.key,
    required this.summary,
    required this.onTap,
    required this.onDelete,
    required this.onReExportPdf,
    required this.onReExportExcel,
    required this.onSyncRequested,
  });

  @override
  Widget build(BuildContext context) {
    final session = summary.session;
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    final dateFormat = DateFormat('dd MMM yyyy, h:mm a');
    final dateStr = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(session.createdAt));
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

    final isDraft = session.status == 'draft';

    return Dismissible(
      key: Key(session.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        // Tapping dismiss triggers the double confirmation flow in the screen
        onDelete(summary);
        return false; // Return false to let the BLoC trigger reload rather than automatic list removal
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20.0),
        color: AppColors.danger,
        child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 28),
      ),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 6.0),
        child: InkWell(
          onTap: () => onTap(summary),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // 1. Status Indicator & Pulse Dot
                Column(
                  children: [
                    if (isDraft) ...[
                      const _PulsingDot(),
                      const SizedBox(height: 6),
                    ],
                    _buildStatusChip(session.status),
                  ],
                ),
                const SizedBox(width: 16),

                // 2. Center Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateStr,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${summary.logCount} logs  ·  ${currencyFormat.format(summary.finalTotal)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.0,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Sync Icon indicator
                _buildSyncIcon(summary.isSynced, () {
                  if (!summary.isSynced) {
                    onSyncRequested(summary);
                  }
                }),

                // 4. Kebab dropdown actions
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (value) {
                    if (value == 'pdf') {
                      onReExportPdf(summary);
                    } else if (value == 'excel') {
                      onReExportExcel(summary);
                    } else if (value == 'delete') {
                      onDelete(summary);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'pdf',
                      child: Row(
                        children: [
                          Icon(Icons.picture_as_pdf_rounded, size: 18, color: AppColors.danger),
                          SizedBox(width: 8),
                          Text('Re-export PDF'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'excel',
                      child: Row(
                        children: [
                          Icon(Icons.table_chart_rounded, size: 18, color: AppColors.accent),
                          SizedBox(width: 8),
                          Text('Re-export Excel'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
                          SizedBox(width: 8),
                          Text('Delete Session'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color chipColor;
    String label;

    if (status == 'draft') {
      chipColor = Colors.orange;
      label = 'Draft';
    } else if (status == 'submitted') {
      chipColor = AppColors.accent;
      label = 'Submitted';
    } else {
      chipColor = AppColors.primary;
      label = 'Exported';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: chipColor,
          fontSize: 10.0,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSyncIcon(bool isSynced, VoidCallback onTapSync) {
    if (isSynced) {
      return const Tooltip(
        message: 'Synced to Cloud',
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.0),
          child: Icon(Icons.cloud_done_rounded, color: AppColors.accent, size: 20),
        ),
      );
    }

    return Tooltip(
      message: 'Local only. Tap to Sync.',
      child: InkWell(
        onTap: onTapSync,
        borderRadius: BorderRadius.circular(12),
        child: const Padding(
          padding: EdgeInsets.all(4.0),
          child: Icon(Icons.cloud_upload_rounded, color: AppColors.warning, size: 20),
        ),
      ),
    );
  }
}

/// Pulsing Orange Dot Animator
class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _pulsingController;

  @override
  void initState() {
    super.initState();
    _pulsingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulsingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulsingController,
      builder: (context, child) {
        final double scale = 0.8 + _pulsingController.value * 0.4;
        final double opacity = 1.0 - _pulsingController.value * 0.5;
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: child,
          ),
        );
      },
      child: Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: Colors.orange,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
