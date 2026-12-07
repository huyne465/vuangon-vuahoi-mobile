import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/store_fixtures.dart';
import '../../helpers/test_di.dart';

const _profile = {'fullName': 'Nguyễn Văn An', 'phone': '+84912345678'};

Finder navItem(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> start(WidgetTester tester) async {
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
}

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Object? Function(RequestOptions) api({
  List<Map<String, Object?>> stores = const [],
  Map<String, Map<String, Object?>> byId = const {},
  Set<String> forbidden = const {},
}) =>
    fakeMeApi(
      profile: _profile,
      stores: stores,
      fallback: fakeStoreApi(byId: byId, forbidden: forbidden, fallback: fakeCatalogApi([])),
    );

void main() {
  testWidgets('a buyer sees three tabs', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api());
    fakeAuth.token = 'saved-session';
    await start(tester);

    expect(find.descendant(of: find.byType(NavigationBar), matching: find.byType(NavigationDestination)), findsNWidgets(3));
    expect(navItem('Quán của tôi'), findsNothing);
  });

  testWidgets('a store member sees four tabs; the store tab shows name, address and role', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api(stores: [membershipJson(role: 'staff')], byId: {'store-1': storeJson(role: 'staff')}));
    fakeAuth.token = 'saved-session';
    await start(tester);

    expect(find.descendant(of: find.byType(NavigationBar), matching: find.byType(NavigationDestination)), findsNWidgets(4));
    await tester.tap(navItem('Quán của tôi'));
    await tester.pumpAndSettle();

    expect(find.text('Tiệm Bánh Nắng'), findsOneWidget);
    expect(find.text('12 Lê Lợi, Quận 1'), findsOneWidget);
    expect(find.text('Nhân viên'), findsOneWidget);
    expect(find.text('Quét vé'), findsOneWidget); // primary action for the counter
  });

  testWidgets('signing out hides the store tab and leaves its screen', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api(stores: [membershipJson()], byId: {'store-1': storeJson()}));
    fakeAuth.token = 'saved-session';
    await start(tester);
    await tester.tap(navItem('Quán của tôi'));
    await tester.pumpAndSettle();
    expect(find.text('Chủ quán'), findsOneWidget);

    await tester.tap(navItem('Tài khoản'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();

    expect(navItem('Quán của tôi'), findsNothing);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.byType(NavigationDestination)), findsNWidgets(3));
    expect(find.text('Đăng nhập để giữ túi'), findsOneWidget); // still on the account tab, state kept
  });

  testWidgets('signing out while on the store tab falls back to Khám phá', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api(stores: [membershipJson()], byId: {'store-1': storeJson()}));
    fakeAuth.token = 'saved-session';
    await start(tester);
    await tester.tap(navItem('Quán của tôi'));
    await tester.pumpAndSettle();

    // Sign out from outside the tab (e.g. the session expired).
    await fakeAuth.signOut();
    await tester.pumpAndSettle();

    expect(navItem('Quán của tôi'), findsNothing);
    expect(find.widgetWithText(AppBar, 'Khám phá'), findsOneWidget);
  });

  testWidgets('several stores: a picker switches between them', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api(
      stores: [membershipJson(name: 'Tiệm Bánh Nắng'), membershipJson(id: 'store-2', name: 'Bia Quán Mưa', role: 'staff')],
      byId: {
        'store-1': storeJson(),
        'store-2': storeJson(id: 'store-2', name: 'Bia Quán Mưa', role: 'staff'),
      },
    ));
    fakeAuth.token = 'saved-session';
    await start(tester);
    await tester.tap(navItem('Quán của tôi'));
    await tester.pumpAndSettle();
    expect(find.text('Chủ quán'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Bia Quán Mưa'));
    await tester.pumpAndSettle();
    expect(find.text('Nhân viên'), findsOneWidget);
    expect(find.text('Chủ quán'), findsNothing);
  });

  testWidgets('lost access: says so instead of showing the store', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api(stores: [membershipJson()], forbidden: {'store-1'}));
    fakeAuth.token = 'saved-session';
    await start(tester);
    await tester.tap(navItem('Quán của tôi'));
    await tester.pumpAndSettle();

    expect(find.text('Bạn không còn quyền với quán này'), findsOneWidget);
    expect(find.text('Chủ quán'), findsNothing);
  });

  testWidgets('store tab fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136); // 320×568
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await useFakeApi(api(
      stores: [membershipJson(), membershipJson(id: 'store-2', name: 'Bia Quán Mưa', role: 'staff')],
      byId: {'store-1': storeJson(), 'store-2': storeJson(id: 'store-2', name: 'Bia Quán Mưa')},
      forbidden: {'store-2'},
    ));
    fakeAuth.token = 'saved-session';
    await start(tester);
    await tester.tap(navItem('Quán của tôi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Bia Quán Mưa')); // the 403 message too
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
