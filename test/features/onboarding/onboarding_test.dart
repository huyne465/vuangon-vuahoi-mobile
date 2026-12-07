import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/core/config/app_config.dart';
import 'package:vuangon_vuahoi/core/di/injection.dart';
import 'package:vuangon_vuahoi/features/onboarding/data/onboarding_seen.dart';
import 'package:vuangon_vuahoi/features/onboarding/presentation/widgets/onboarding_art.dart';

import '../../helpers/catalog_fixtures.dart';
import '../../helpers/test_di.dart';

Future<void> openFreshInstall(WidgetTester tester) async {
  await useFakeApi(fakeCatalogApi([]));
  await useOnboardingSeen(false);
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
}

Finder get _discoverBar => find.descendant(of: find.byType(AppBar), matching: find.text('Khám phá'));

void main() {
  testWidgets('Rive on but no onboarding.riv: the static art still shows', (tester) async {
    await useFakeApi(fakeCatalogApi([]));
    OnboardingArt.riveEnabled = true; // after useFakeApi, which turns it off
    await useOnboardingSeen(false);
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.shopping_bag_outlined), findsOneWidget);
  });

  testWidgets('fresh install: four pages, then Khám phá, and the guide is not shown again', (tester) async {
    await openFreshInstall(tester);
    expect(find.text('Bữa tối ngon, giá hời'), findsOneWidget);
    expect(find.text('Bỏ qua'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Tiếp'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Bận thì hủy sớm'), findsOneWidget);
    expect(find.text('Bỏ qua'), findsNothing);

    await tester.tap(find.text('Bắt đầu khám phá'));
    await tester.pumpAndSettle();
    expect(_discoverBar, findsOneWidget);
    expect(sl<OnboardingSeen>().seen, isTrue);
  });

  testWidgets('Bỏ qua skips to Khám phá and remembers it', (tester) async {
    await openFreshInstall(tester);
    await tester.tap(find.text('Bỏ qua'));
    await tester.pumpAndSettle();
    expect(_discoverBar, findsOneWidget);
    expect(sl<OnboardingSeen>().seen, isTrue);
  });

  testWidgets('already seen: straight to Khám phá', (tester) async {
    await useFakeApi(fakeCatalogApi([]));
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    expect(find.text('Bữa tối ngon, giá hời'), findsNothing);
    expect(_discoverBar, findsOneWidget);
  });

  testWidgets('every page fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136); // 320×568
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openFreshInstall(tester);
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Tiếp'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Bắt đầu khám phá'), findsOneWidget);
  });

  testWidgets('payments on: the reserve page talks about paying online', (tester) async {
    await useFakeApi(fakeCatalogApi([]));
    await useOnboardingSeen(false);
    sl<AppConfig>().paymentsOn.value = true;
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Đặt túi, trả online'), findsOneWidget);
    expect(find.text('Đặt giữ 0đ'), findsNothing);
  });
}
