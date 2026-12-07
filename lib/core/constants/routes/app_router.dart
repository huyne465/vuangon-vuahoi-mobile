import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../features/auth/presentation/bloc/profile_bloc.dart';
import '../../../features/auth/presentation/screens/account_screen.dart';
import '../../../features/auth/presentation/screens/edit_profile_screen.dart';
import '../../../features/catalog/domain/entities/bag.dart';
import '../../../features/catalog/presentation/bloc/bag_detail_bloc.dart';
import '../../../features/catalog/presentation/bloc/bag_detail_event.dart';
import '../../../features/catalog/presentation/bloc/discover_bloc.dart';
import '../../../features/catalog/presentation/bloc/discover_event.dart';
import '../../../features/catalog/presentation/screens/bag_detail_screen.dart';
import '../../../features/catalog/presentation/screens/discover_screen.dart';
import '../../di/injection.dart';
import '../../widgets/main_shell.dart';
import 'app_routes.dart';

/// Each screen's bloc is created here, from DI, and closed when the route goes away.
GoRouter buildRouter({required bool showStoreTab}) {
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
                  builder: (_, _) => BlocProvider(
                    create: (_) => sl<DiscoverBloc>()..add(const DiscoverRequested()),
                    child: const DiscoverScreen(),
                  ),
                  routes: [
                    // Above the tab bar: the detail has its own bottom action bar.
                    GoRoute(
                      path: 'bag/:id',
                      parentNavigatorKey: root,
                      builder: (_, state) => BlocProvider(
                        create: (_) => sl<BagDetailBloc>(
                          param1: state.pathParameters['id']!,
                          param2: state.extra is Bag ? state.extra as Bag : null, // the list's copy, if any
                        )..add(const BagDetailRequested()),
                        child: const BagDetailScreen(),
                      ),
                    ),
                  ],
                )
              else if (tab.path == AppRoutes.account)
                GoRoute(
                  path: tab.path,
                  builder: (_, _) => const AccountScreen(), // AuthBloc comes from app.dart
                  routes: [
                    GoRoute(
                      path: 'profile',
                      parentNavigatorKey: root,
                      builder: (_, _) => BlocProvider(create: (_) => sl<ProfileBloc>(), child: const EditProfileScreen()),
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
