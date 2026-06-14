import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'responsive_builder.dart';

class AppScaffold extends StatelessWidget {
  final dynamic title; // Can be String or Widget
  final Widget body;
  final List<Widget>? actions;
  final Widget? bottomBar;
  final Widget? floatingActionButton;
  final bool usePadding;

  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.bottomBar,
    this.floatingActionButton,
    this.usePadding = true,
  });

  @override
  Widget build(BuildContext context) {
    final isTablet = ResponsiveBuilder.isTablet(context);
    final padding = isTablet ? 24.0 : 16.0;

    Widget titleWidget;
    if (title is String) {
      titleWidget = Text(
        title as String,
        style: const TextStyle(fontWeight: FontWeight.bold),
      );
    } else if (title is Widget) {
      titleWidget = title as Widget;
    } else {
      titleWidget = const SizedBox.shrink();
    }

    return Scaffold(
      appBar: AppBar(
        title: titleWidget,
        actions: actions,
        elevation: 0.0,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        centerTitle: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: usePadding
              ? EdgeInsets.all(padding)
              : EdgeInsets.zero,
          child: body,
        ),
      ),
      bottomNavigationBar: bottomBar,
      floatingActionButton: floatingActionButton,
    );
  }
}
