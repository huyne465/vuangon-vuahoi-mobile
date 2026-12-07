# Vừa Ngon Vừa Hời (mobile): working notes

Flutter app, BLoC + clean architecture, feature-first. The layout mirrors
`app_pro_guidepass` so the same team reads both apps the same way.

```sh
flutter analyze && flutter test                                   # must both be clean before a commit
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000       # local API from the Android emulator
```

## Layers

```
lib/
  main.dart              crash hooks → AppLogger, Supabase.initialize (restores the session), initDependencies(), Bloc.observer, runApp
  app.dart               MaterialApp.router under the app-wide AuthBloc (who is signed in)
  core/                  shared by every feature: abstracts, di, error, logging, network, constants, utils, widgets
  features/<name>/
    data/                datasources (Dio + safeCall), models (fromJson, extend the entity), repositories (impl + guard)
    domain/              entities (Equatable, no JSON), repository contracts, use cases
    presentation/        bloc (event/state/bloc), screens, widgets
```

Dependencies point one way: `presentation → domain ← data`.
- `domain/` imports no `dio`, `flutter` or `get_it`.
- Screens never call a repository or Dio. They read bloc state and `add` events.
- Ephemeral widget state (a sheet's picks before "Apply", a text field) may stay in `setState`.

## Errors

```
Dio ─ ErrorInterceptor ─▶ ServerException(code, status) | NetworkException     (data)
          BaseRepository.guard ─▶ Left(ServerFailure(code) | NetworkFailure | UnexpectedFailure)   (domain)
                    bloc state.failure ─▶ failureHint(failure) for the user, the log for us   (presentation)
```

- `ServerFailure.code` is the backend's `{code}` (NOT_FOUND, RATE_LIMITED, …). Branch on it, never on the message.
- `UnexpectedFailure` means our bug (bad parse). `guard` logs it with the stack trace.
- Sign-in errors come from Supabase Auth, not our API: `SupabaseAuthDataSource` keeps Supabase's code (`otp_expired`, `invalid_credentials`, `over_email_send_rate_limit`) as the `ServerFailure.code`.

## Logging

Logs print only in debug builds. Release prints nothing and sends nothing (no telemetry).
There is one format, one line per event:

```
13:36:18.043 I/HTTP  #1 GET /catalog/bags?q=banh
13:36:20.083 I/HTTP  #1 200 2045ms
13:36:20.203 D/Bloc  DiscoverBloc loading(…) → success(7 túi, BagQuery(all, soonest, "banh"))
13:37:44.010 W/HTTP  #8 404 92ms NOT_FOUND "bag not found" GET /catalog/bags/9b1f
13:37:44.011 E/App   uncaught …
```

- `#id` ties a request to its outcome.
- Headers are never printed, so tokens stay out of logs.
- Interceptor order is `Auth → Error → Logger`, so the logger sees the classified error.
- Keep each state's `toString()` short (status, counts, query). AppBlocObserver prints one line per change.
- Use `AppLogger.d/i/w/e(tag, message)` for app logs, not `print`/`debugPrint`.

## Adding a feature (checklist)

1. `domain/entities`: Equatable classes, no JSON.
2. `domain/repositories`: the contract, returning `Future<Either<Failure, T>>`.
3. `domain/usecases`: one class per action, `extends UseCase<T, Params>`.
4. `data/models`: `XModel extends X` with `fromJson`.
5. `data/datasources`: `extends BaseRemoteDataSource`, each call wrapped in `safeCall`.
6. `data/repositories`: `with BaseRepository`, each call wrapped in `guard`.
7. `presentation/bloc`: sealed events, a state with `Status`, the bloc. Use `restartable()` when a newer request should win.
8. Register in `core/di/injection.dart`: lazy singletons for data/domain, `registerFactory` (or `registerFactoryParam`) for the bloc.
9. Route in `core/constants/routes/`: add the path to `AppRoutes`, and create the bloc with `BlocProvider` in the route builder. A bloc that must not outlive part of a screen (the sign-in form, reset by signing out) is created where that part is shown.

## Tests

- No mocking framework.
- Data/domain tests and widget tests call `useFakeApi(respond)` (`test/helpers/test_di.dart`). This builds a fresh DI graph with the real Dio and interceptors, and `FakeHttpAdapter` in place of the network.
- `useFakeApi` also puts `FakeAuthDataSource` in place of Supabase Auth, signed out. Set `fakeAuth.token` to start signed in; `FakeAuthDataSource.validCode` and `validPassword` sign in.
- Bloc tests use a small fake repository that returns a set `Either`.
- Debounce and timing: build the bloc inside `fakeAsync`, or `tester.pump(duration)` in widget tests. Never use real sleeps.
- Layout: keep a small-phone, text-scale-2 test (`320×568`, `textScaleFactorTestValue = 2`) per screen.
- The test font is much wider than Be Vietnam Pro. When asserting alignment, use a wide enough test screen.

## Responsive sizing (flutter_screenutil)

`VnvhApp` wraps the app in `ScreenUtilInit(designSize: Size(360, 800), minTextAdapt: true, splitScreenMode: true)`.
360×800 is the phone the UI was tuned on, so it renders exactly as designed there and scales on other screens.

- **Fonts:** `.sp` lives only in `app_theme.dart` (the text theme, via `_scaled` and `_displayStyle`) and in the rare widget that
  sets an explicit `fontSize` (the ticket code). Widgets use `Theme.of(context).textTheme`. Never turn off the system text
  scale: Dynamic Type must keep working on top of `.sp`.
- **Horizontal** paddings, gaps and widths: `.w`. **Vertical** paddings, gaps and heights: `.h`.
  **Radii and square sizes** (icons, icon boxes, thumbnails, QR, spinners, `EdgeInsets.all`): `.r`.
- **Never scale:** 1px hairlines and borders (and the 2px progress-bar slot), aspect ratios, and sizes derived from the
  real layout width. Touch targets stay at least 48 logical px: use `buttonHeight(52)` (`core/utils/responsive.dart`,
  `max(48, 52.h)`) for button heights.
- Dropping `const` where a `.w`/`.h`/`.r` is used is expected (extensions are not constant).
- Tests use logical sizes (`320×568`, `360×800`, `430×932`) and run through `VnvhApp`, so `ScreenUtilInit` is present.
  A test that measures a scaled value on another width compares with `16.w`, not `16`.

## Loading

First load with nothing on screen: draw the real widgets with sample data inside `LoadingSkeleton`
(`core/widgets/loading_skeleton.dart`; sample data like `placeholderBag`, `placeholderTicket`), never a centred spinner.
Refreshes with data already on screen keep the thin `LinearProgressIndicator` or pull-to-refresh; do not flash a skeleton
over real data. `BagImage` is cached on disk and decoded at display size; widget tests replace it through `BagImage.testBuilder`
(set in `useFakeApi`).
