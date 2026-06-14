import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';

class IndianCurrencyFormatter extends TextInputFormatter {
  final _formatter = NumberFormat.decimalPattern('en_IN');

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    // Strip everything except digits and decimal point
    String cleanText = newValue.text.replaceAll(RegExp(r'[^\d.]'), '');

    // Handle multiple decimal points
    final dotCount = '.'.allMatches(cleanText).length;
    if (dotCount > 1) {
      return oldValue;
    }

    // Split into integer and fractional parts
    List<String> parts = cleanText.split('.');
    String integerPart = parts[0];
    String fractionalPart = parts.length > 1 ? parts[1] : '';

    // Limit fractional part to 2 digits
    if (fractionalPart.length > 2) {
      fractionalPart = fractionalPart.substring(0, 2);
    }

    // Format the integer part
    if (integerPart.isNotEmpty) {
      final number = int.tryParse(integerPart);
      if (number != null) {
        integerPart = _formatter.format(number);
      }
    }

    // Reconstruct the string
    String newText = integerPart;
    if (cleanText.contains('.')) {
      newText += '.' + fractionalPart;
    }

    // Keep selection position relative to the end of the text
    int selectionOffset = newText.length - (newValue.text.length - newValue.selection.end);
    if (selectionOffset < 0) selectionOffset = 0;
    if (selectionOffset > newText.length) selectionOffset = newText.length;

    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: selectionOffset),
    );
  }
}

class CurrencyInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final String? errorText;

  const CurrencyInputField({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
    this.readOnly = false,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
        IndianCurrencyFormatter(),
      ],
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: isLight ? AppColors.textPrimaryLight : AppColors.textPrimaryDark,
      ),
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        prefixIcon: Icon(
          Icons.currency_rupee_rounded,
          size: 18.0,
          color: isLight ? AppColors.primary : AppColors.accent,
        ),
        filled: true,
        fillColor: theme.colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: BorderSide(
            color: isLight ? AppColors.borderLight : AppColors.borderDark,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: BorderSide(
            color: isLight ? AppColors.borderLight : AppColors.borderDark,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
