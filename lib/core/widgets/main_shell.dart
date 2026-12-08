import 'package:floating_modern_navbar/floating_modern_navbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../constants/routes/app_routes.dart';
import '../constants/themes/app_theme.dart';
import '../utils/platform.dart';

class ShellTab {
  const ShellTab(this.path, this.label, this.icon, this.activeIcon);
  final String path;
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const buyerTabs = [
  ShellTab(AppRoutes.discover, 'Khám phá', Icons.explore_outlined, Icons.explore),
  ShellTab(AppRoutes.tickets, 'Vé của tôi', Icons.confirmation_number_outlined, Icons.confirmation_number),
  ShellTab(AppRoutes.account, 'Tài khoản', Icons.person_outline, Icons.person),
];

/// Shown only while the signed-in account belongs to a store (see [MainShell]).
const storeTab = ShellTab(AppRoutes.store, 'Quán của tôi', Icons.storefront_outlined, Icons.storefront);

/// Bottom tab bar around the current branch; each tab keeps its own stack.
///
/// The router always holds every branch ([tabs], the store tab last). The bar lists the store tab only
/// while `AuthBloc` says the account has a store, so signing in or out never rebuilds the router and
/// the other tabs keep their navigation state. Branch indexes of the buyer tabs never change.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell, required this.tabs});
  final StatefulNavigationShell shell;
  final List<ShellTab> tabs;

  @override
  Widget build(BuildContext context) {
    final hasStore = context.select((AuthBloc bloc) => bloc.state.me?.stores.isNotEmpty ?? false);
    final shown = [for (final tab in tabs) if (hasStore || tab != storeTab) tab];
    final current = shell.currentIndex;
    // Lost the store (sign-out, removed from it) while on its tab: fall back to the first tab.
    if (current >= shown.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => shell.goBranch(0));
    }
    final glass = navBarVariant == FloatingNavBarVariant.glassmorphism;
    return Scaffold(
      extendBody: true, // the floating bar overlaps the body; tab lists add `paddingOf(context).bottom`
      body: shell,
      bottomNavigationBar: FloatingModernNavBar(
        variant: navBarVariant,
        items: [
          for (final tab in shown) FloatingNavBarItem(icon: tab.icon, activeIcon: tab.activeIcon, label: tab.label),
        ],
        currentIndex: current < shown.length ? current : 0,
        onTap: (i) => shell.goBranch(i, initialLocation: i == current),
        // Item colors are the item *background*; label colors tint icon + label.
        // Selected = solid price-tag block (no tinted chip), others transparent.
        selectedItemColor: AppColors.primaryStrong,
        selectedLabelColor: Colors.white,
        unselectedItemColor: Colors.transparent,
        unselectedLabelColor: AppColors.muted,
        // Glass keeps the package's frosted defaults; Modern is a white pill with a hairline border.
        backgroundColor: glass ? null : Colors.white,
        borderColor: glass ? null : AppColors.line,
      ),
    );
  }
}

/// Stand-in screen until each tab's feature task lands .
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: Text('Đang xây dựng')),
      );
}
