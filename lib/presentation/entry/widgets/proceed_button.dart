import 'dart:math';
import 'package:flutter/material.dart';

class ProceedButton extends StatefulWidget {
  final VoidCallback onPressed;

  const ProceedButton({super.key, required this.onPressed});

  @override
  State<ProceedButton> createState() => ProceedButtonState();
}

class ProceedButtonState extends State<ProceedButton> with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
  }

  /// Triggers a physical horizontal shake animation on validation errors.
  void shake() {
    _shakeController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        // Create an oscillating sine wave for X offset translation
        final offset = sin(_shakeController.value * pi * 5) * 8.0 * (1.0 - _shakeController.value);
        return Transform.translate(
          offset: Offset(offset, 0.0),
          child: child,
        );
      },
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: widget.onPressed,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            elevation: 3.0,
            shadowColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Review & Price'),
              SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
