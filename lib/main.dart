import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/constants/config/env.dart';
import 'core/di/injection.dart';
import 'core/logging/app_bloc_observer.dart';
import 'core/logging/app_logger.dart';
import 'core/widgets/splash_overlay.dart';
import 'features/onboarding/data/onboarding_seen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Every crash lands in the same log stream as HTTP and bloc lines.
  FlutterError.onError = (details) {
    AppLogger.e('App', details.exceptionAsString());
    FlutterError.presentError(details); // keeps Flutter's full diagnostic (widget chain, stack)
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.e('App', 'uncaught $error', stack: stack);
    return true;
  };

  // The bundled fonts are SIL OFL: their licence ships with the app (Settings > Licences).
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in [
      ('Be Vietnam Pro', 'OFL-BeVietnamPro.txt'),
      ('Bricolage Grotesque', 'OFL-BricolageGrotesque.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([family], await rootBundle.loadString('assets/fonts/$file'));
    }
  });

  // Restores the saved session before the first frame, so the app opens signed in.
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
    debug: false, // our own Auth lines go through AppLogger
    authOptions: const FlutterAuthClientOptions(detectSessionInUri: false), // codes, not links
  );
  initDependencies();
  sl.registerSingleton(OnboardingSeen(await SharedPreferences.getInstance()));
  Bloc.observer = AppBlocObserver();

  // Decoded while the native splash is still up, so the animated one starts on the same picture.
  final logo = Completer<void>();
  void ready() => logo.isCompleted ? null : logo.complete();
  const AssetImage(splashLogo)
      .resolve(ImageConfiguration.empty)
      .addListener(ImageStreamListener((_, _) => ready(), onError: (_, _) => ready()));
  await logo.future;

  AppLogger.i('App', 'start api=$apiBaseUrl');
  runApp(const VnvhApp());
}
