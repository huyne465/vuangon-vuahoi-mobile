import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'bag_detail_screen.dart';
import 'catalog.dart';
import 'config.dart';
import 'core/network/dio_client.dart';
import 'discover_screen.dart';
import 'theme.dart';

class _Tab {
  const _Tab(this.path, this.label, this.icon);
  final String path;
  final String label;
  final IconData icon;
}

const _buyerTabs = [
  _Tab('/discover', 'Khám phá', Icons.explore_outlined),
  _Tab('/tickets', 'Vé của tôi', Icons.confirmation_number_outlined),
  _Tab('/account', 'Tài khoản', Icons.person_outline),
];
const _storeTab = _Tab('/store', 'Quán của tôi', Icons.storefront_outlined);

GoRouter _buildRouter({required List<_Tab> tabs, required CatalogApi catalog}) {
  final root = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: root,
    initialLocation: tabs.first.path,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _Shell(shell: shell, tabs: tabs),
        branches: [
          for (final tab in tabs)
            StatefulShellBranch(routes: [
              if (tab.path == '/discover')
                GoRoute(
                  path: tab.path,
                  builder: (context, _) => DiscoverScreen(
                    catalog: catalog,
                    onOpen: (bag) => context.push('/discover/bag/${bag.id}', extra: bag),
                  ),
                  routes: [
                    // Above the tab bar: the detail has its own bottom action bar.
                    GoRoute(
                      path: 'bag/:id',
                      parentNavigatorKey: root,
                      builder: (_, state) => BagDetailScreen(
                        catalog: catalog,
                        id: state.pathParameters['id']!,
                        initial: state.extra is Bag ? state.extra as Bag : null,
                      ),
                    ),
                  ],
                )
              else
                GoRoute(path: tab.path, builder: (_, _) => _Placeholder(tab.label)),
            ]),
        ],
      ),
    ],
  );
}

class VnvhApp extends StatefulWidget {
  const VnvhApp({super.key, this.showStoreTab = false, this.catalog});

  /// True when the signed-in account belongs to a store (wired to `GET /me` in T09).
  final bool showStoreTab;

  /// Injected in tests; the real app talks to [apiBaseUrl].
  final CatalogApi? catalog;

  @override
  State<VnvhApp> createState() => _VnvhAppState();
}

class _VnvhAppState extends State<VnvhApp> {
  late final GoRouter _router = _buildRouter(
    tabs: [..._buyerTabs, if (widget.showStoreTab) _storeTab],
    // Signed-out for now; T05 passes the Supabase session token.
    catalog: widget.catalog ?? CatalogApi(buildDio(baseUrl: apiBaseUrl, accessToken: () => null)),
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Vừa Ngon Vừa Hời',
        theme: buildTheme(),
        routerConfig: _router,
        debugShowCheckedModeBanner: false,
      );
}

class _Shell extends StatelessWidget {
  const _Shell({required this.shell, required this.tabs});
  final StatefulNavigationShell shell;
  final List<_Tab> tabs;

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
class _Placeholder extends StatelessWidget {
  const _Placeholder(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: Text('Đang xây dựng')),
      );
}
