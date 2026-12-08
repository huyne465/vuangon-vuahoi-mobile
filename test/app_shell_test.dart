import 'package:floating_modern_navbar/floating_modern_navbar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/core/utils/platform.dart';

import 'helpers/catalog_fixtures.dart';
import 'helpers/test_di.dart';

Finder navItem(String label) =>
    find.descendant(of: navBar, matching: find.text(label));

void main() {
  setUp(() => useFakeApi(fakeCatalogApi([])));
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Glass on iOS, Modern on Android', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(kIOS, isTrue);
    expect(navBarVariant, FloatingNavBarVariant.glassmorphism);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(kAndroid, isTrue);
    expect(navBarVariant, FloatingNavBarVariant.modern);
  });

  testWidgets('the shell builds the bar in the variant of the platform', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    expect(
      tester.widget<FloatingModernNavBar>(navBar).variant,
      FloatingNavBarVariant.glassmorphism,
    );
    debugDefaultTargetPlatformOverride = null; // before the framework's end-of-test invariant check
  });

  // Regression: item color is the item's background, so it must differ from
  // the icon/label color or the tab reads as a blank block.
  testWidgets('tab icons and labels stand out from their background', (tester) async {
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    final bar = tester.widget<FloatingModernNavBar>(navBar);
    expect(bar.selectedLabelColor, isNot(bar.selectedItemColor));
    expect(bar.unselectedLabelColor, isNot(bar.unselectedItemColor));
  });

  testWidgets('320x568 at text scale 2.0 does not overflow', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(navBar, findsOneWidget);
  });

  testWidgets('the last Discover card scrolls fully above the bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await useFakeApi(
      fakeCatalogApi([
        for (var i = 0; i < 6; i++) bagJson(id: 'bag-$i', name: 'Túi số $i'),
      ]),
    );
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();

    final position = tester.state<ScrollableState>(mainList).position;
    for (var i = 0; i < 3; i++) {
      position.jumpTo(position.maxScrollExtent); // the extent of a lazy list firms up as cards are built
      await tester.pump();
    }
    await tester.pumpAndSettle();
    final lastCardBottom = tester.widgetList(find.byType(Card)).map((w) => tester.getBottomLeft(find.byWidget(w)).dy).reduce((a, b) => a > b ? a : b);
    expect(lastCardBottom, lessThanOrEqualTo(tester.getTopLeft(navBar).dy));
  });

  testWidgets('a buyer sees three tabs and lands on Khám phá', (tester) async {
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle(); // let the catalog request finish

    expect(navItem('Khám phá'), findsOneWidget);
    expect(navItem('Vé của tôi'), findsOneWidget);
    expect(navItem('Tài khoản'), findsOneWidget);
    expect(navItem('Quán của tôi'), findsNothing);
    expect(find.widgetWithText(AppBar, 'Khám phá'), findsOneWidget);
  });

  testWidgets('tapping a tab opens its screen', (tester) async {
    await tester.pumpWidget(const VnvhApp());
    await tester.pump(); // the app builds once the screen size is known

    await tester.tap(navItem('Vé của tôi'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Vé của tôi'), findsOneWidget);

    await tester.tap(navItem('Tài khoản'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Tài khoản'), findsOneWidget);
  });

  testWidgets(
    'an animated splash covers the first second, then only the app is left',
    (tester) async {
      await tester.pumpWidget(const VnvhApp());
      await tester.pump();
      expect(find.text('Vừa Ngon Vừa Hời'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('Vừa Ngon Vừa Hời'), findsNothing);
      expect(find.widgetWithText(AppBar, 'Khám phá'), findsOneWidget);
    },
  );

  testWidgets('no splash when the phone asks for less motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const VnvhApp());
    await tester.pump();
    expect(find.text('Vừa Ngon Vừa Hời'), findsNothing);
    await tester.pumpAndSettle();
  });
}
