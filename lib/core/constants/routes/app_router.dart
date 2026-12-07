import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../bag_detail_screen.dart';
import '../../../catalog.dart';
import '../../../discover_screen.dart';
import '../../widgets/main_shell.dart';
import 'app_routes.dart';

GoRouter buildRouter({required bool showStoreTab, required CatalogApi catalog}) {
  final root = GlobalKey<NavigatorState>();
  final tabs = [...buyerTabs, if (showStoreTab) storeTab];
  return GoRouter(
    navigatorKey: root,
    initialLocation: AppRoutes.discover,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell, tabs: tabs),
        branches: [
          for (final tab in tabs)
            StatefulShellBranch(routes: [
              if (tab.path == AppRoutes.discover)
                GoRoute(
                  path: tab.path,
                  builder: (context, _) => DiscoverScreen(
                    catalog: catalog,
                    onOpen: (bag) => context.push(AppRoutes.bag(bag.id), extra: bag),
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
                GoRoute(path: tab.path, builder: (_, _) => PlaceholderScreen(tab.label)),
            ]),
        ],
      ),
    ],
  );
}
