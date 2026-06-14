import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/class_classifier.dart';
import '../../../data/local/models/local_entry_model.dart';
import 'class_badge_widget.dart';

class EntryRowWidget extends StatelessWidget {
  final LocalEntryModel entry;
  final TextEditingController lengthController;
  final TextEditingController circumferenceController;
  final ValueChanged<String> onLengthChanged;
  final ValueChanged<String> onCircumferenceChanged;
  final ValueChanged<LogClass> onClassOverridden;
  final VoidCallback onDeletePressed;
  final String? lengthError;
  final String? circumferenceError;
  final bool isTablet;

  const EntryRowWidget({
    super.key,
    required this.entry,
    required this.lengthController,
    required this.circumferenceController,
    required this.onLengthChanged,
    required this.onCircumferenceChanged,
    required this.onClassOverridden,
    required this.onDeletePressed,
    this.lengthError,
    this.circumferenceError,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    final cellHeight = isTablet ? 56.0 : 48.0;

    return Row(
      children: [
        // 1. Row Number
        Container(
          width: 40.0,
          alignment: Alignment.center,
          child: Text(
            '${entry.rowNumber}',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondaryLight,
              fontSize: isTablet ? 14.0 : 12.0,
            ),
          ),
        ),

        // 2. Length Input Cell
        Expanded(
          flex: 2,
          child: Container(
            height: cellHeight,
            padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
            child: TextField(
              controller: lengthController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: onLengthChanged,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: TextStyle(fontSize: isTablet ? 14.0 : 12.0),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                hintText: 'Length',
                errorText: lengthError,
                errorStyle: const TextStyle(height: 0, fontSize: 0), // Hide text, border handles indication
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: lengthError != null ? AppColors.danger : AppColors.primary,
                    width: 1.5,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: lengthError != null ? AppColors.danger : AppColors.borderLight,
                    width: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ),

        // 3. Circumference Input Cell
        Expanded(
          flex: 2,
          child: Container(
            height: cellHeight,
            padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
            child: TextField(
              controller: circumferenceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: onCircumferenceChanged,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: TextStyle(fontSize: isTablet ? 14.0 : 12.0),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                hintText: 'Circumference',
                errorText: circumferenceError,
                errorStyle: const TextStyle(height: 0, fontSize: 0),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: circumferenceError != null ? AppColors.danger : AppColors.primary,
                    width: 1.5,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: circumferenceError != null ? AppColors.danger : AppColors.borderLight,
                    width: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ),

        // 4. CFT Output (Read-only, grey surface)
        Expanded(
          flex: 2,
          child: Container(
            height: cellHeight - 4.0,
            margin: const EdgeInsets.symmetric(horizontal: 4.0),
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.08),
              borderRadius: BorderRadius.circular(4.0),
              border: Border.all(color: AppColors.borderLight, width: 0.8),
            ),
            child: Text(
              entry.cft > 0 ? entry.cft.toStringAsFixed(4) : '—',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: isTablet ? 14.0 : 12.0,
                color: entry.cft > 0 ? AppColors.textPrimaryLight : AppColors.textSecondaryLight,
              ),
            ),
          ),
        ),

        // 5. Log Class Badge Dropdown Trigger
        Expanded(
          flex: 3,
          child: Container(
            height: cellHeight,
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            alignment: Alignment.centerLeft,
            child: ClassBadgeWidget(
              logClass: LogClass.values.firstWhere(
                (lc) => lc.name == entry.logClass,
                orElse: () => LogClass.unclassified,
              ),
              isOverridden: entry.isClassOverridden,
              onClassSelected: onClassOverridden,
            ),
          ),
        ),

        // 6. Delete Row Button
        Container(
          width: 44.0,
          alignment: Alignment.center,
          child: IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 20),
            onPressed: onDeletePressed,
            tooltip: 'Delete Log Row',
          ),
        ),
      ],
    );
  }
}
