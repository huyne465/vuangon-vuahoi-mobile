import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/core/location/device_location.dart';
import 'package:vuangon_vuahoi/core/location/geo.dart';
import 'package:vuangon_vuahoi/features/catalog/data/models/bag_model.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/reservation_fixtures.dart';
import '../../helpers/test_di.dart';

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 7200); // tall: the list builds every card
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void useSmallPhoneLargeText(WidgetTester tester) {
  tester.view.physicalSize = const Size(640, 1136); // 320x568
  tester.view.devicePixelRatio = 2.0;
  tester.platformDispatcher.textScaleFactorTestValue = 2.0;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

// The phone is in District 1, a few hundred metres from "near".
const _here = GeoPoint(10.7769, 106.7009);

void main() {
  final far = bagJson(id: 'far', name: 'Túi ở xa', storeId: 's-far', storeName: 'Quán Hà Nội', lat: 21.0285, lng: 105.8542);
  final near = bagJson(id: 'near', name: 'Túi ở gần', storeId: 's-near', storeName: 'Quán Gần', lat: 10.7781, lng: 106.7019);
  final near2 = bagJson(id: 'near2', name: 'Túi thứ hai', storeId: 's-near', storeName: 'Quán Gần', lat: 10.7781, lng: 106.7019);
  final unknown = bagJson(id: 'none', name: 'Túi chưa có toạ độ', storeId: 's-none', storeName: 'Quán Mới', lat: null, lng: null);

  Future<void> pickNearest(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Bộ lọc'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Gần tôi'));
    await tester.tap(find.text('Xem kết quả'));
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

  group('Store coordinates', () {
    test('parse from the API and may be missing', () {
      expect(BagModel.fromJson(near).store.point, const GeoPoint(10.7781, 106.7019));
      expect(BagModel.fromJson(unknown).store.point, isNull);
    });
  });

  group('Gần tôi', () {
    testWidgets('sorts by distance, bags without coordinates last, and shows distances', (tester) async {
      usePhoneScreen(tester);
      final api = await useFakeApi(fakeCatalogApi([unknown, far, near]));
      fakeLocation.result = const Right(_here);
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();
      expect(fakeLocation.asked, 0); // never at launch
      expect(top(tester, 'Túi chưa có toạ độ'), lessThan(top(tester, 'Túi ở gần')));

      await pickNearest(tester);

      expect(fakeLocation.asked, 1);
      expect(api.last.uri.queryParameters.containsKey('sort'), isFalse); // the server never sees it
      expect(top(tester, 'Túi ở gần'), lessThan(top(tester, 'Túi ở xa')));
      expect(top(tester, 'Túi ở xa'), lessThan(top(tester, 'Túi chưa có toạ độ')));
      expect(find.text('Quán Gần · Quận 1 · 170 m'), findsOneWidget);
      expect(find.textContaining(RegExp(r'Quán Hà Nội · Quận 1 · 11\d\d km')), findsOneWidget);
      expect(find.text('Quán Mới · Quận 1'), findsOneWidget); // no distance without coordinates
    });

    testWidgets('without permission keeps the default order and explains', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(fakeCatalogApi([far, near]));
      fakeLocation.result = const Left(LocationProblem.deniedForever);
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      await pickNearest(tester);

      expect(top(tester, 'Túi ở xa'), lessThan(top(tester, 'Túi ở gần')));
      expect(find.textContaining('Quyền xem vị trí đang tắt'), findsOneWidget);
      expect(find.textContaining(RegExp(r'\d (m|km)$')), findsNothing); // no distances
      await tester.tap(find.text('Mở cài đặt'));
      expect(fakeLocation.settingsOpenedFor, LocationProblem.deniedForever);
    });
  });

  group('Bản đồ', () {
    testWidgets('shows one marker per store; the store card opens the right bag', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(fakeCatalogApi([far, near, near2, unknown]));
      fakeLocation.result = const Right(_here);
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Bản đồ'));
      await tester.pumpAndSettle();

      expect(fakeLocation.asked, 1);
      expect(find.byTooltip('Danh sách'), findsOneWidget);
      expect(find.byKey(const ValueKey('store-marker-s-far')), findsOneWidget);
      expect(find.byKey(const ValueKey('store-marker-s-near')), findsOneWidget);
      expect(find.byKey(const ValueKey('store-marker-s-none')), findsNothing); // cannot be placed
      expect(find.byKey(const ValueKey('my-position')), findsOneWidget);
      expect(find.text('2'), findsOneWidget); // count badge of the store with two bags
      expect(find.text('© OpenStreetMap'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('store-marker-s-near')));
      await tester.pumpAndSettle();
      expect(find.text('Túi ở gần'), findsOneWidget);
      expect(find.text('Túi thứ hai'), findsOneWidget);
      expect(find.text('Túi ở xa'), findsNothing);

      await tester.tap(find.text('Túi thứ hai'));
      await tester.pumpAndSettle();
      expect(find.text('Hôm nay, 19:00–21:00'), findsOneWidget); // bag detail
    });

    testWidgets('without permission the map still works and explains', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(fakeCatalogApi([near]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Bản đồ'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('store-marker-s-near')), findsOneWidget);
      expect(find.byKey(const ValueKey('my-position')), findsNothing);
      expect(find.textContaining('Chưa có quyền xem vị trí'), findsOneWidget);
      await tester.tap(find.text('Cho phép'));
      expect(fakeLocation.asked, 2);
    });

    testWidgets('store card and filter sheet fit a small phone with large text', (tester) async {
      useSmallPhoneLargeText(tester);
      await useFakeApi(fakeCatalogApi([near, near2]));
      fakeLocation.result = const Right(_here);
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Bộ lọc'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.widgetWithText(ChoiceChip, 'Gần tôi'), 50, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Gần tôi'));
      await tester.scrollUntilVisible(find.text('Xem kết quả'), 100, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Xem kết quả'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Bản đồ'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('store-marker-s-near')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Đóng').hitTestable(), findsOneWidget);
    });
  });

  group('Chỉ đường', () {
    testWidgets('on the bag detail opens Google Maps directions', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(fakeCatalogApi([near]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Túi ở gần'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Chỉ đường'));
      await tester.tap(find.text('Chỉ đường'));

      expect(fakeLauncher.opened, [Uri.parse('https://www.google.com/maps/dir/?api=1&destination=10.7781,106.7019')]);
    });

    testWidgets('is hidden when the store has no coordinates', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(fakeCatalogApi([unknown]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Túi chưa có toạ độ'));
      await tester.pumpAndSettle();

      expect(find.text('Chỉ đường'), findsNothing);
    });

    testWidgets('on the ticket opens Google Maps directions', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(fakeMeApi(
        profile: const {'fullName': 'Nguyễn Văn An', 'phone': '+84912345678'},
        fallback: fakeReservationsApi(tickets: [ticketJson()], fallback: fakeCatalogApi([near])),
      ));
      fakeAuth.token = 'saved-session';
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Vé của tôi')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Túi bánh mì cuối ngày'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Chỉ đường'));
      await tester.tap(find.text('Chỉ đường'));

      expect(fakeLauncher.opened.single.toString(), contains('destination=10.7781,106.7019'));
    });
  });
}
