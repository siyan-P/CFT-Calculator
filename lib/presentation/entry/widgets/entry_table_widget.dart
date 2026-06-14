import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/local/models/local_entry_model.dart';
import '../bloc/entry_bloc.dart';
import 'entry_row_widget.dart';

class EntryTableWidget extends StatelessWidget {
  final List<LocalEntryModel> entries;
  final Map<String, String?> validationErrors;
  final bool isTablet;

  const EntryTableWidget({
    super.key,
    required this.entries,
    required this.validationErrors,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final minWidth = isTablet ? double.infinity : 640.0;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        width: isTablet ? MediaQuery.of(context).size.width - 32.0 : minWidth,
        constraints: BoxConstraints(
          minWidth: isTablet ? 640.0 : minWidth,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sticky Table Header
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10.0),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.borderLight, width: 1.5),
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 40.0,
                    child: Text(
                      '#',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Text(
                        'Length (ft)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                          fontSize: isTablet ? 13.0 : 11.0,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Text(
                        'Width / Circum (in)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                          fontSize: isTablet ? 13.0 : 11.0,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Text(
                        'CFT Volume',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                          fontSize: isTablet ? 13.0 : 11.0,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Text(
                        'Classification',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                          fontSize: isTablet ? 13.0 : 11.0,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 44.0,
                    child: Text(
                      'Action',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Rows List
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: entries.length,
              separatorBuilder: (context, index) => const Divider(
                color: AppColors.borderLight,
                height: 4.0,
                thickness: 0.5,
              ),
              itemBuilder: (context, index) {
                final entry = entries[index];
                final bloc = context.read<EntryBloc>();
                final controllers = bloc.getControllers(
                  entry.id,
                  initialLen: entry.lengthFeet,
                  initialCir: entry.circumferenceInches,
                );

                return EntryRowWidget(
                  entry: entry,
                  lengthController: controllers.len,
                  circumferenceController: controllers.cir,
                  lengthError: validationErrors['${entry.id}_length'],
                  circumferenceError: validationErrors['${entry.id}_circumference'],
                  isTablet: isTablet,
                  onLengthChanged: (val) {
                    bloc.add(FieldUpdated(entry.id, 'length', val));
                  },
                  onCircumferenceChanged: (val) {
                    bloc.add(FieldUpdated(entry.id, 'circumference', val));
                  },
                  onClassOverridden: (val) {
                    bloc.add(ClassOverridden(entry.id, val));
                  },
                  onDeletePressed: () {
                    _showDeleteConfirmation(context, entry);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, LocalEntryModel entry) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Delete row #${entry.rowNumber}?'),
          content: const Text('This cannot be undone and will remove all dimensions for this log.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                context.read<EntryBloc>().add(RowDeleted(entry.id));
                Navigator.pop(dialogContext);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}
