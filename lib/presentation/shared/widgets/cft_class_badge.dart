import 'package:flutter/material.dart';
import '../../../core/utils/class_classifier.dart';

enum BadgeSize { small, large }

class CFTClassBadge extends StatelessWidget {
  final LogClass logClass;
  final BadgeSize size;
  final String? customLabel;

  const CFTClassBadge({
    super.key,
    required this.logClass,
    this.size = BadgeSize.small,
    this.customLabel,
  });

  @override
  Widget build(BuildContext context) {
    final color = logClass.badgeColor;
    final isSmall = size == BadgeSize.small;
    final labelText = customLabel ?? logClass.displayName;

    final double verticalPadding = isSmall ? 3.0 : 6.0;
    final double horizontalPadding = isSmall ? 8.0 : 14.0;
    final double fontSize = isSmall ? 10.0 : 13.0;

    return Semantics(
      label: 'Log classification: $labelText',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(6.0),
          border: Border.all(
            color: color.withOpacity(0.35),
            width: 1.0,
          ),
        ),
        child: Text(
          labelText,
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
