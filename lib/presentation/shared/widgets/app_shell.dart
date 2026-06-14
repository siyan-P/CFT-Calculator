import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import 'responsive_builder.dart';

class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTablet = ResponsiveBuilder.isTablet(context);

    if (isTablet) {
      return Scaffold(
        body: Row(
          children: [
            Semantics(
              label: 'Side Navigation Rail',
              child: NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: (index) => _onTabSelected(context, index),
                labelType: NavigationRailLabelType.all,
                backgroundColor: theme.brightness == Brightness.dark
                    ? const Color(0xff121212)
                    : const Color(0xfff8f9fa),
                selectedIconTheme: const IconThemeData(color: AppColors.primary, size: 28),
                selectedLabelTextStyle: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                unselectedIconTheme: IconThemeData(
                  color: theme.brightness == Brightness.dark
                      ? Colors.white54
                      : Colors.black54,
                  size: 24,
                ),
                unselectedLabelTextStyle: TextStyle(
                  color: theme.brightness == Brightness.dark
                      ? Colors.white54
                      : Colors.black54,
                  fontSize: 12,
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: Text('Home'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.history_outlined),
                    selectedIcon: Icon(Icons.history_rounded),
                    label: Text('History'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings_rounded),
                    label: Text('Settings'),
                  ),
                ],
              ),
            ),
            const VerticalDivider(thickness: 1, width: 1, color: Color(0xffe0e0e0)),
            Expanded(
              child: navigationShell,
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Semantics(
        label: 'Bottom Navigation Bar',
        child: BottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) => _onTabSelected(context, index),
          selectedItemColor: AppColors.primary,
          unselectedItemColor: theme.brightness == Brightness.dark
              ? Colors.white54
              : Colors.black54,
          showUnselectedLabels: true,
          type: BottomNavigationBarType.fixed,
          backgroundColor: theme.brightness == Brightness.dark
              ? const Color(0xff1e1e1e)
              : Colors.white,
          elevation: 8,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_outlined),
              activeIcon: Icon(Icons.history_rounded),
              label: 'History',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }

  void _onTabSelected(BuildContext context, int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }
}
