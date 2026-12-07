import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/config/app_config.dart';
import 'core/constants/routes/app_router.dart';
import 'core/constants/routes/app_routes.dart';
import 'core/constants/themes/app_theme.dart';
import 'core/abstracts/base_usecase.dart';
import 'core/di/injection.dart';
import 'core/widgets/splash_overlay.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'features/reservations/domain/pickup_reminders.dart';
import 'features/reservations/domain/usecases/reservation_usecases.dart';

/// Expects `initDependencies()` to have run (main.dart, or `useFakeApi` in tests).
class VnvhApp extends StatefulWidget {
  const VnvhApp({super.key});

  @override
  State<VnvhApp> createState() => _VnvhAppState();
}

class _VnvhAppState extends State<VnvhApp> {
  late final GoRouter _router = buildRouter();

  @override
  void initState() {
    super.initState();
    // Tapping a reminder opens its ticket (after the first frame when it launched the app).
    sl<AppConfig>().load(); // payments on or off: only the booking button's wording depends on it
    sl<PickupReminders>().init((id) {
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _router.push(AppRoutes.ticket(id)))
        ..scheduleFrame(); // an idle app draws no frame on its own
    });
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  // Who is signed in is app-wide: every screen below can read AuthBloc.
  Widget build(BuildContext context) => BlocProvider(
    lazy:
        false, // restore the saved session at launch, not when a screen first asks
    create: (_) => sl<AuthBloc>()..add(const AuthStarted()),
    child: BlocListener<AuthBloc, AuthState>(
      listenWhen: (before, now) => before.session != now.session,
      // Signed out: another account must not get this one's reminders. Signed in (also at launch):
      // loading the tickets re-syncs the reminders, so they stay right after a reinstall or a new phone.
      listener: (_, auth) => auth.session == AuthSession.signedIn
          ? sl<GetMyReservationsUsecase>()(const NoParams())
          : auth.session == AuthSession.signedOut
          ? sl<PickupReminders>().cancelAll()
          : null,
      // 360x800 is the phone the layout was tuned on; sizes scale from there (see AGENTS.md).
      child: ScreenUtilInit(
        designSize: const Size(360, 800),
        minTextAdapt: true,
        splitScreenMode: true,
        // Android can report a 0x0 window for the first frame (and while in the background). ScreenUtil only
        // rebuilds public widgets when the size changes, so private ones built then would keep 0 for every
        // `.w`/`.h`/`.r`: wait for a real size, and never rescale to an empty one.
        ensureScreenSize: true,
        rebuildFactor: (old, now) => !now.size.isEmpty && old.size != now.size,
        // The theme reads `.sp`, so it is built here, after ScreenUtil knows the screen.
        builder: (context, _) => MaterialApp.router(
          title: 'Vừa Ngon Vừa Hời',
          theme: buildTheme(),
          routerConfig: _router,
          debugShowCheckedModeBanner: false,
          builder: (context, child) => SplashOverlay(child: child!),
        ),
      ),
    ),
  );
}
