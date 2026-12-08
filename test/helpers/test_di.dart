import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:floating_modern_navbar/floating_modern_navbar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vuangon_vuahoi/features/onboarding/data/onboarding_seen.dart';
import 'package:vuangon_vuahoi/features/onboarding/presentation/widgets/onboarding_art.dart';
import 'package:vuangon_vuahoi/features/onboarding/presentation/widgets/onboarding_demo.dart';
import 'package:vuangon_vuahoi/core/location/device_location.dart';
import 'package:vuangon_vuahoi/core/media/photo_picker.dart';
import 'package:vuangon_vuahoi/features/catalog/presentation/widgets/bag_image.dart';
import 'package:vuangon_vuahoi/features/catalog/presentation/widgets/bags_map.dart';
import 'package:vuangon_vuahoi/core/di/injection.dart';
import 'package:vuangon_vuahoi/features/payment/presentation/widgets/payment_web_view.dart';
import 'package:vuangon_vuahoi/features/auth/data/datasources/auth_remote_datasource.dart';

import 'package:vuangon_vuahoi/features/reservations/domain/pickup_reminders.dart';

import 'fake_auth_datasource.dart';
import 'fake_pickup_reminders.dart';
import 'fake_http_adapter.dart';
import 'fake_location.dart';
import 'fake_photo_picker.dart';

/// The floating bottom tab bar of the main shell.
final navBar = find.byType(FloatingModernNavBar);

/// After `scrollUntilVisible` the [target] may sit just inside the view, under the floating nav bar:
/// scroll [list] until it ends above the bar, so a tap lands on the target and not on the bar.
Future<void> scrollClearOfNavBar(WidgetTester tester, Finder list, Finder target) async {
  await tester.pumpAndSettle(); // the drags of scrollUntilVisible still coast
  final under = tester.getBottomLeft(target).dy - (tester.getTopLeft(navBar).dy - 8);
  if (under <= 0) return;
  final position = tester.state<ScrollableState>(list).position;
  position.jumpTo((position.pixels + under).clamp(0, position.maxScrollExtent));
  await tester.pump();
}

/// The screen's main vertical list, for `scrollUntilVisible` (a search field and the category tiles
/// carry their own horizontal scrollables, so `find.byType(Scrollable).first` can pick the wrong one).
final mainList = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;

/// A fresh DI graph for one test: real Dio, interceptors, datasources and
/// repositories, with [FakeHttpAdapter] standing in for the network and
/// [FakeAuthDataSource] for Supabase Auth (signed out; reach it with [fakeAuth]).
Future<FakeHttpAdapter> useFakeApi([Object? Function(RequestOptions options)? respond]) async {
  // No sockets or disk cache in widget tests: bag photos show the placeholder.
  OnboardingArt.riveEnabled = false; // the native Rive runtime stays out of widget tests
  OnboardingDemo.loop = false; // the onboarding demo plays once, so pumpAndSettle ends
  BagImage.testBuilder = (_) => const ColoredBox(color: Colors.grey);
  // No platform web view in tests: VNPay is a button that "finishes" by heading to the return URL.
  PaymentWebView.testBuilder = (_, onReturn) =>
      Center(child: TextButton(onPressed: onReturn, child: const Text('Giả lập VNPay xong')));
  PackageInfo.setMockInitialValues(
    appName: 'vnvh',
    packageName: 'vn.test',
    version: '1.2.3',
    buildNumber: '45',
    buildSignature: '',
  );
  await sl.reset();
  initDependencies(baseUrl: 'https://api.test');
  await useOnboardingSeen(true);
  sl.unregister<AuthRemoteDataSource>();
  sl.registerSingleton<AuthRemoteDataSource>(FakeAuthDataSource());
  sl.unregister<PickupReminders>();
  sl.registerSingleton<PickupReminders>(FakePickupReminders());
  sl.unregister<DeviceLocation>();
  sl.registerSingleton<DeviceLocation>(FakeDeviceLocation());
  sl.unregister<ExternalLauncher>();
  sl.registerSingleton<ExternalLauncher>(FakeExternalLauncher());
  sl.unregister<PhotoPicker>();
  sl.registerSingleton<PhotoPicker>(FakePhotoPicker());
  mapTileLayer = () => const SizedBox.shrink(); // never fetch tiles in tests
  final adapter = FakeHttpAdapter(respond);
  sl<Dio>().httpClientAdapter = adapter;
  return adapter;
}

/// Whether this install already saw the first-launch guide (tests default to yes, so they land on Khám phá).
Future<void> useOnboardingSeen(bool seen) async {
  SharedPreferences.setMockInitialValues({if (seen) 'onboarding_seen_v1': true});
  if (sl.isRegistered<OnboardingSeen>()) sl.unregister<OnboardingSeen>();
  sl.registerSingleton(OnboardingSeen(await SharedPreferences.getInstance()));
}

FakeAuthDataSource get fakeAuth => sl<AuthRemoteDataSource>() as FakeAuthDataSource;

FakePickupReminders get fakeReminders => sl<PickupReminders>() as FakePickupReminders;

FakeDeviceLocation get fakeLocation => sl<DeviceLocation>() as FakeDeviceLocation;

FakeExternalLauncher get fakeLauncher => sl<ExternalLauncher>() as FakeExternalLauncher;

FakePhotoPicker get fakePhotoPicker => sl<PhotoPicker>() as FakePhotoPicker;
