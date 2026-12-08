import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/core/config/app_config.dart';
import 'package:vuangon_vuahoi/core/di/injection.dart';
import 'package:vuangon_vuahoi/features/onboarding/data/onboarding_seen.dart';
import 'package:vuangon_vuahoi/features/onboarding/presentation/widgets/onboarding_art.dart';

import 'package:vuangon_vuahoi/features/onboarding/presentation/widgets/onboarding_demo.dart';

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
  testWidgets('Rive on but no onboarding.riv: the mini-app demo shows instead', (tester) async {
    await useFakeApi(fakeCatalogApi([]));
    OnboardingArt.riveEnabled = true; // after useFakeApi, which turns it off
    await useOnboardingSeen(false);
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingDemo), findsOneWidget);
    expect(find.text('Tiết kiệm 40.000đ'), findsOneWidget);
  });

  testWidgets('fresh install: four pages, then Khám phá, and the guide is not shown again', (tester) async {
    await openFreshInstall(tester);
    expect(find.text('Bữa tối ngon, giá hời'), findsOneWidget);
    expect(find.text('Bỏ qua'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Tiếp'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Túi có vấn đề? Báo trong 2 giờ'), findsOneWidget);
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

  testWidgets('every page fits a wide phone too (the demo reuses widgets sized with .r)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2424); // 540×1212, the emulator
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await openFreshInstall(tester);
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Tiếp'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('payments on: the reserve page talks about paying online', (tester) async {
    await useFakeApi(fakeCatalogApi([]));
    await useOnboardingSeen(false);
    sl<AppConfig>().paymentsOn.value = true;
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Giữ túi, thanh toán trong 5 phút'), findsOneWidget);
    expect(find.text('Đặt giữ 0đ'), findsNothing);
    expect(find.text('Giữ túi & thanh toán'), findsOneWidget); // the demo's button
  });

  testWidgets('online and cash both offered: the reserve page names both ways to pay', (tester) async {
    await useFakeApi(fakeCatalogApi([]));
    await useOnboardingSeen(false);
    sl<AppConfig>()
      ..paymentsOn.value = true
      ..paymentMethods.value = const ['online', 'cash'];
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Giữ túi, trả online hoặc tiền mặt'), findsOneWidget);
    expect(find.text('Giữ túi, thanh toán trong 5 phút'), findsNothing);
  });

  testWidgets('each scene plays one cycle and ends on its last frame', (tester) async {
    await openFreshInstall(tester); // pumpAndSettle already ran page 1 to its end
    expect(find.text('Tiết kiệm 40.000đ'), findsOneWidget);
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('94.000đ'), findsWidgets);
    expect(find.text('Đặt giữ 0đ'), findsNWidgets(2)); // the page title and the demo's button
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('ĐÃ NHẬN'), findsOneWidget);
    expect(find.text('7K3M 9QXP'), findsOneWidget);
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Đã gửi · đang chờ duyệt'), findsOneWidget);
    expect(find.textContaining('trong vòng 2 giờ sau khi nhận'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion: the demo is on its final frame at once, with no time passing', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true, size: Size(360, 640)),
        child: ScreenUtilInit(
          designSize: const Size(360, 640),
          builder: (_, _) => const Scaffold(body: OnboardingDemo(OnboardingScene.report, active: true)),
        ),
      ),
    ));
    expect(find.text('Báo lỗi túi'), findsOneWidget);
    expect(find.text('Đã gửi · đang chờ duyệt'), findsOneWidget);
  });
}
