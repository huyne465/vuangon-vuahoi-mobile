import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';

import 'fixtures.dart';

Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  testWidgets('a buyer sees three tabs and lands on Khám phá', (tester) async {
    await tester.pumpWidget(VnvhApp(catalog: FakeCatalog([])));

    expect(navItem('Khám phá'), findsOneWidget);
    expect(navItem('Vé của tôi'), findsOneWidget);
    expect(navItem('Tài khoản'), findsOneWidget);
    expect(navItem('Quán của tôi'), findsNothing);
    expect(find.widgetWithText(AppBar, 'Khám phá'), findsOneWidget);
  });

  testWidgets('tapping a tab opens its screen', (tester) async {
    await tester.pumpWidget(VnvhApp(catalog: FakeCatalog([])));

    await tester.tap(navItem('Vé của tôi'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Vé của tôi'), findsOneWidget);

    await tester.tap(navItem('Tài khoản'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Tài khoản'), findsOneWidget);
  });

  testWidgets('a store member also gets the Quán của tôi tab', (tester) async {
    await tester.pumpWidget(VnvhApp(showStoreTab: true, catalog: FakeCatalog([])));

    await tester.tap(navItem('Quán của tôi'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Quán của tôi'), findsOneWidget);
  });
}
