import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';

import 'helpers/catalog_fixtures.dart';
import 'helpers/test_di.dart';

Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  setUp(() => useFakeApi(fakeCatalogApi([])));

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

  testWidgets('an animated splash covers the first second, then only the app is left', (tester) async {
    await tester.pumpWidget(const VnvhApp());
    await tester.pump();
    expect(find.text('Vừa Ngon Vừa Hời'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Vừa Ngon Vừa Hời'), findsNothing);
    expect(find.widgetWithText(AppBar, 'Khám phá'), findsOneWidget);
  });

  testWidgets('no splash when the phone asks for less motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const VnvhApp());
    await tester.pump();
    expect(find.text('Vừa Ngon Vừa Hời'), findsNothing);
    await tester.pumpAndSettle();
  });
}
