import 'package:flutter/material.dart';

class ResponsiveBuilder extends StatelessWidget {
  final Widget phone;
  final Widget tablet;

  const ResponsiveBuilder({
    super.key,
    required this.phone,
    required this.tablet,
  });

  static bool isTablet(BuildContext context) {
    return MediaQuery.of(context).size.width >= 600.0;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 600.0) {
          return tablet;
        }
        return phone;
      },
    );
  }
}
