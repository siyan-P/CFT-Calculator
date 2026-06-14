import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class AddRowButton extends StatelessWidget {
  final VoidCallback onPressed;

  const AddRowButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add_rounded, color: AppColors.accent, size: 20),
      label: const Text('Add log'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accent,
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
        ),
        side: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
    );
  }
}
