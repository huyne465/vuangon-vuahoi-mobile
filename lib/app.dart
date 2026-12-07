import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/constants/routes/app_router.dart';
import 'core/constants/themes/app_theme.dart';
import 'core/di/injection.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';

/// Expects `initDependencies()` to have run (main.dart, or `useFakeApi` in tests).
class VnvhApp extends StatefulWidget {
  const VnvhApp({super.key, this.showStoreTab = false});

  /// True when the signed-in account belongs to a store (wired to `GET /me` in T09).
  final bool showStoreTab;

  @override
  State<VnvhApp> createState() => _VnvhAppState();
}

class _VnvhAppState extends State<VnvhApp> {
  late final GoRouter _router = buildRouter(showStoreTab: widget.showStoreTab);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  // Who is signed in is app-wide: every screen below can read AuthBloc.
  Widget build(BuildContext context) => BlocProvider(
        lazy: false, // restore the saved session at launch, not when a screen first asks
        create: (_) => sl<AuthBloc>()..add(const AuthStarted()),
        child: MaterialApp.router(
          title: 'Vừa Ngon Vừa Hời',
          theme: buildTheme(),
          routerConfig: _router,
          debugShowCheckedModeBanner: false,
        ),
      );
}
