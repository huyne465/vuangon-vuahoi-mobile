import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../features/apply/domain/entities/store_application.dart';
import '../../../features/apply/presentation/bloc/application_bloc.dart';
import '../../../features/apply/presentation/bloc/apply_bloc.dart';
import '../../../features/apply/presentation/screens/apply_screen.dart';
import '../../../features/apply/presentation/screens/application_status_screen.dart';
import '../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../../features/auth/presentation/bloc/auth_state.dart';
import '../../../features/auth/presentation/bloc/delete_account_bloc.dart';
import '../../../features/auth/presentation/bloc/profile_bloc.dart';
import '../../../features/auth/presentation/screens/account_screen.dart';
import '../../../features/auth/presentation/screens/delete_account_screen.dart';
import '../../../features/auth/presentation/screens/edit_profile_screen.dart';
import '../../../features/auth/presentation/screens/settings_screen.dart';
import '../../../features/catalog/domain/entities/bag.dart';
import '../../../features/catalog/presentation/bloc/bag_detail_bloc.dart';
import '../../../features/catalog/presentation/bloc/bag_detail_event.dart';
import '../../../features/catalog/presentation/bloc/discover_bloc.dart';
import '../../../features/catalog/presentation/bloc/discover_event.dart';
import '../../../features/catalog/presentation/screens/bag_detail_screen.dart';
import '../../../features/catalog/presentation/screens/discover_screen.dart';
import '../../../features/revenue/presentation/bloc/revenue_bloc.dart';
import '../../../features/revenue/presentation/screens/revenue_screen.dart';
import '../../../features/reservations/domain/entities/reservation.dart';
import '../../../features/reservations/presentation/bloc/reserve_bloc.dart';
import '../../../features/payment/presentation/bloc/payment_bloc.dart';
import '../../../features/payment/presentation/screens/payment_screen.dart';
import '../../../features/pickup/presentation/bloc/pickup_bloc.dart';
import '../../../features/pickup/presentation/screens/pickup_scan_screen.dart';
import '../../../features/reservations/presentation/bloc/issue_bloc.dart';
import '../../../features/reservations/presentation/bloc/ticket_bloc.dart';
import '../../../features/reservations/presentation/screens/issue_screen.dart';
import '../../../features/reservations/presentation/bloc/tickets_bloc.dart';
import '../../../features/reservations/presentation/screens/ticket_screen.dart';
import '../../../features/reservations/presentation/screens/tickets_screen.dart';
import '../../../features/onboarding/data/onboarding_seen.dart';
import '../../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../../features/orders/presentation/bloc/orders_bloc.dart';
import '../../../features/schedule/presentation/bloc/schedule_bloc.dart';
import '../../../features/schedule/presentation/screens/schedule_screen.dart';
import '../../../features/store/presentation/bloc/store_bloc.dart';
import '../../../features/store/presentation/screens/store_screen.dart';
import '../../../features/templates/domain/entities/bag_template.dart';
import '../../../features/templates/presentation/bloc/template_form_bloc.dart';
import '../../../features/templates/presentation/bloc/templates_bloc.dart';
import '../../../features/templates/presentation/screens/template_form_screen.dart';
import '../../../features/templates/presentation/screens/templates_screen.dart';
import '../../di/injection.dart';
import '../../widgets/main_shell.dart';
import 'app_routes.dart';

/// Each screen's bloc is created here, from DI, and closed when the route goes away.
GoRouter buildRouter() {
  final root = GlobalKey<NavigatorState>();
  final tabs = [...buyerTabs, storeTab]; // MainShell hides the store tab from non-members
  return GoRouter(
    navigatorKey: root,
    initialLocation: sl<OnboardingSeen>().seen ? AppRoutes.discover : AppRoutes.welcome,
    routes: [
      GoRoute(path: AppRoutes.welcome, parentNavigatorKey: root, builder: (_, _) => const OnboardingScreen()),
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
                      builder: (_, state) => MultiBlocProvider(
                        providers: [
                          BlocProvider(
                            create: (_) => sl<BagDetailBloc>(
                              param1: state.pathParameters['id']!,
                              param2: state.extra is Bag ? state.extra as Bag : null, // the list's copy, if any
                            )..add(const BagDetailRequested()),
                          ),
                          BlocProvider(create: (_) => sl<ReserveBloc>(param1: state.pathParameters['id']!)),
                        ],
                        child: const BagDetailScreen(),
                      ),
                      routes: [
                        // The account tab's flow; leaves with `true` once signed in with a profile.
                        GoRoute(
                          path: 'sign-in',
                          parentNavigatorKey: root,
                          builder: (_, _) => BlocListener<AuthBloc, AuthState>(
                            listenWhen: (_, auth) => auth.session == AuthSession.signedIn && auth.me?.profile != null,
                            listener: (context, _) => context.pop(true),
                            child: const AccountScreen(),
                          ),
                        ),
                      ],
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
                    GoRoute(
                      path: 'apply',
                      parentNavigatorKey: root,
                      builder: (_, state) => BlocProvider(
                        create: (_) => sl<ApplyBloc>(),
                        child: ApplyScreen(initial: state.extra is StoreApplication ? state.extra as StoreApplication : null),
                      ),
                      routes: [
                        GoRoute(
                          path: 'status',
                          parentNavigatorKey: root,
                          builder: (_, _) => BlocProvider(
                            create: (_) => sl<ApplicationBloc>()..add(const ApplicationRequested()),
                            child: const ApplicationStatusScreen(),
                          ),
                        ),
                      ],
                    ),
                    GoRoute(
                      path: 'settings',
                      parentNavigatorKey: root,
                      builder: (_, _) => const SettingsScreen(),
                      routes: [
                        GoRoute(
                          path: 'delete',
                          parentNavigatorKey: root,
                          builder: (_, _) => BlocProvider(
                            create: (_) => sl<DeleteAccountBloc>(),
                            child: const DeleteAccountScreen(),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              else if (tab.path == AppRoutes.tickets)
                GoRoute(
                  path: tab.path,
                  builder: (_, _) => BlocProvider(
                    create: (_) => sl<TicketsBloc>()..add(const TicketsStarted()),
                    child: const TicketsScreen(),
                  ),
                  routes: [
                    // Above the tab bar, like the bag detail. Opened from the list or right after booking.
                    GoRoute(
                      path: ':id',
                      parentNavigatorKey: root,
                      builder: (_, state) => BlocProvider(
                        create: (_) => sl<TicketBloc>(
                          param1: state.pathParameters['id']!,
                          param2: state.extra is Reservation ? state.extra as Reservation : null, // shown while it refreshes
                        )..add(const TicketRequested()),
                        child: TicketScreen(justBooked: state.uri.queryParameters['booked'] == '1'),
                      ),
                      routes: [
                        GoRoute(
                          path: 'issue',
                          parentNavigatorKey: root,
                          builder: (_, state) => BlocProvider(
                            create: (_) => sl<IssueBloc>(param1: state.pathParameters['id']!),
                            child: const IssueScreen(),
                          ),
                        ),
                        GoRoute(
                          path: 'pay',
                          parentNavigatorKey: root,
                          builder: (_, state) => BlocProvider(
                            create: (_) => sl<PaymentBloc>(param1: state.pathParameters['id']!)..add(const PaymentStarted()),
                            child: const PaymentScreen(),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              else if (tab.path == AppRoutes.store)
                GoRoute(
                  path: tab.path,
                  builder: (_, _) => MultiBlocProvider(
                    providers: [
                      BlocProvider(create: (_) => sl<StoreBloc>()),
                      BlocProvider(create: (_) => sl<OrdersBloc>()),
                    ],
                    child: const StoreScreen(),
                  ),
                  routes: [
                    GoRoute(
                      path: 'scan/:storeId',
                      parentNavigatorKey: root,
                      builder: (_, state) => BlocProvider(
                        create: (_) => sl<PickupBloc>(param1: state.pathParameters['storeId']!),
                        child: const PickupScanScreen(),
                      ),
                    ),
                    GoRoute(
                      path: 'revenue/:storeId',
                      parentNavigatorKey: root,
                      builder: (_, state) => BlocProvider(
                        create: (_) => sl<RevenueBloc>(param1: state.pathParameters['storeId']!)..add(const RevenueRequested()),
                        child: const RevenueScreen(),
                      ),
                    ),
                    GoRoute(
                      path: 'schedule/:storeId',
                      parentNavigatorKey: root,
                      builder: (_, state) => BlocProvider(
                        create: (_) => sl<ScheduleBloc>(param1: state.pathParameters['storeId']!)..add(const ScheduleDayChosen(0)),
                        child: ScheduleScreen(canEdit: state.extra == true),
                      ),
                    ),
                    GoRoute(
                      path: 'templates/:storeId',
                      parentNavigatorKey: root,
                      builder: (_, state) {
                        final storeId = state.pathParameters['storeId']!;
                        return BlocProvider(
                          create: (_) => sl<TemplatesBloc>(param1: storeId)..add(const TemplatesRequested()),
                          child: TemplatesScreen(storeId: storeId, canEdit: state.extra == true),
                        );
                      },
                      routes: [
                        GoRoute(
                          path: 'edit',
                          parentNavigatorKey: root,
                          builder: (_, state) => BlocProvider(
                            create: (_) => sl<TemplateFormBloc>(
                              param1: state.pathParameters['storeId']!,
                              param2: state.extra as BagTemplate?,
                            ),
                            child: const TemplateFormScreen(),
                          ),
                        ),
                      ],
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
