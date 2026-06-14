import 'package:flutter/material.dart';
import '../../../core/utils/class_classifier.dart';

class ClassBadgeWidget extends StatelessWidget {
  final LogClass logClass;
  final bool isOverridden;
  final ValueChanged<LogClass> onClassSelected;

  const ClassBadgeWidget({
    super.key,
    required this.logClass,
    required this.isOverridden,
    required this.onClassSelected,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<LogClass>(
      onSelected: onClassSelected,
      tooltip: 'Change Classification',
      itemBuilder: (context) => LogClass.values.map((lc) {
        return PopupMenuItem<LogClass>(
          value: lc,
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: lc.badgeColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(lc.displayName),
            ],
          ),
        );
      }).toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        decoration: BoxDecoration(
          color: logClass.badgeColor.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: logClass.badgeColor.withOpacity(0.3), width: 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: logClass.badgeColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              logClass.displayName,
              style: TextStyle(
                fontSize: 12.0,
                color: logClass.badgeColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isOverridden) ...[
              const SizedBox(width: 4),
              Icon(
                Icons.edit,
                size: 10.0,
                color: logClass.badgeColor,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
