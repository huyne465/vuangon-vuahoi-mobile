import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/routes/app_routes.dart';

class ShellTab {
  const ShellTab(this.path, this.label, this.icon);
  final String path;
  final String label;
  final IconData icon;
}

const buyerTabs = [
  ShellTab(AppRoutes.discover, 'Khám phá', Icons.explore_outlined),
  ShellTab(AppRoutes.tickets, 'Vé của tôi', Icons.confirmation_number_outlined),
  ShellTab(AppRoutes.account, 'Tài khoản', Icons.person_outline),
];

/// Shown only to accounts that belong to a store (wired to `GET /me` in T09).
const storeTab = ShellTab(AppRoutes.store, 'Quán của tôi', Icons.storefront_outlined);

/// Bottom tab bar around the current branch; each tab keeps its own stack.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell, required this.tabs});
  final StatefulNavigationShell shell;
  final List<ShellTab> tabs;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            for (final tab in tabs) NavigationDestination(icon: Icon(tab.icon), label: tab.label),
          ],
        ),
      );
}

/// Stand-in screen until each tab's feature task lands (T07 tickets, T05 account, ...).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: Text('Đang xây dựng')),
      );
}
