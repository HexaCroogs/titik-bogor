import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_nav_bar.dart';

/// Wraps the main tabs and shows the bottom navigation bar.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The screens inside handle the keyboard themselves.
      resizeToAvoidBottomInset: false,
      body: navigationShell,
      bottomNavigationBar: AppNavBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) => navigationShell.goBranch(
          index,
          // Tapping the tab you are already on goes back to its first screen.
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
