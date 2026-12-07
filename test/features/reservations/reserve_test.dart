import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';

import 'package:vuangon_vuahoi/features/reservations/presentation/widgets/ticket_stamp.dart';
import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_auth_datasource.dart';
import '../../helpers/reservation_fixtures.dart';
import '../../helpers/test_di.dart';

const _profile = {'fullName': 'Nguyễn Văn An', 'phone': '+84912345678'};

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Future<void> openBread(WidgetTester tester) async {
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Túi bánh mì cuối ngày'));
  await tester.pumpAndSettle();
}

/// Scrolls the portion cards clear of the bottom bar, then taps "N phần ăn".
Future<void> pickPortions(WidgetTester tester, int n) async {
  await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
  await tester.pumpAndSettle();
  await tester.tap(find.text('$n phần ăn'));
  await tester.pumpAndSettle();
}

Iterable<RequestOptions> posts(List<RequestOptions> requests) =>
    requests.where((r) => r.method == 'POST' && r.path == '/reservations');

void main() {
  testWidgets('a signed-in buyer picks 2 bags and gets a ticket to show at the store', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(profile: _profile, fallback: fakeReservationsApi(fallback: fakeCatalogApi([bagJson()]))));
    fakeAuth.token = 'saved-session';
    await openBread(tester);

    // 1 to 3 portions, whatever the stock (6 here).
    for (final n in [1, 2, 3]) {
      expect(find.text('$n phần ăn'), findsOneWidget);
    }
    expect(find.text('4 phần ăn'), findsNothing);
    await pickPortions(tester, 3);
    await pickPortions(tester, 2);
    expect(find.text('Tiết kiệm 82.000đ'), findsOneWidget); // 2 × (70.000 − 29.000), on the card
    expect(find.text('58.000đ'), findsNWidgets(2)); // the card and the bottom bar total

    await tester.tap(find.text('Đặt giữ 0đ'));
    await tester.pumpAndSettle();

    final post = posts(api.requests).single;
    expect(post.data, {'listingId': 'bag-1', 'quantity': 2});
    expect(post.headers['Idempotency-Key'], matches(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'));
    expect(post.headers['Authorization'], 'Bearer saved-session');

    expect(find.text('Đã giữ túi cho bạn'), findsOneWidget);
    expect(find.text('ĐÃ GIỮ'), findsOneWidget); // stamped, with the slam since it was just booked
    expect(tester.widget<TicketStamp>(find.byType(TicketStamp)).animate, isTrue);
    expect(find.text('7K3M 9QXP'), findsOneWidget);
    expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
    expect(find.text('Trả 58.000đ tại quán khi nhận túi'), findsOneWidget);

    // Back to the list, which reloads so it shows the stock after this booking.
    await tester.tap(find.text('Xem túi khác'));
    await tester.pumpAndSettle();
    expect(api.requests.where((r) => r.path == '/catalog/bags'), hasLength(2));
  });

  testWidgets('cannot pick more bags than are left', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(profile: _profile, fallback: fakeCatalogApi([bagJson(quantityLeft: 2)])));
    fakeAuth.token = 'saved-session';
    await openBread(tester);

    expect(find.text('1 phần ăn'), findsOneWidget);
    expect(find.text('2 phần ăn'), findsOneWidget);
    expect(find.text('3 phần ăn'), findsNothing);
  });

  testWidgets('choosing a portion count changes the total and the booked quantity', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(profile: _profile, fallback: fakeReservationsApi(fallback: fakeCatalogApi([bagJson()]))));
    fakeAuth.token = 'saved-session';
    await openBread(tester);
    expect(find.text('Thanh toán tại quán'), findsOneWidget);
    expect(find.text('70.000đ'), findsNWidgets(2)); // price block + bar's struck total

    await pickPortions(tester, 3);
    expect(find.text('87.000đ'), findsNWidgets(2)); // card + bar total
    expect(find.text('210.000đ'), findsOneWidget); // struck original total

    await tester.tap(find.text('Đặt giữ 0đ'));
    await tester.pumpAndSettle();
    expect(posts(api.requests).single.data, {'listingId': 'bag-1', 'quantity': 3});
  });

  testWidgets('sold out: no portion cards, no booking', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(profile: _profile, fallback: fakeCatalogApi([bagJson(quantityLeft: 0)])));
    fakeAuth.token = 'saved-session';
    await openBread(tester);

    expect(find.text('1 phần ăn'), findsNothing);
    expect(find.text('Đặt giữ 0đ'), findsNothing);
    expect(find.text('Đã hết túi'), findsWidgets);
  });

  testWidgets('the detail fits a small phone with large text and reduced motion', (tester) async {
    tester.view.physicalSize = const Size(640, 1136); // 320×568
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await useFakeApi(fakeMeApi(profile: _profile, fallback: fakeCatalogApi([bagJson()])));
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Còn 6 túi'), 200, scrollable: mainList); // below the Discover header
    await tester.tap(find.text('Còn 6 túi')); // large text pushes the name below the fold
    await tester.pumpAndSettle();
    // The tall bar covers the cards on a screen this small, so press the card's handler directly.
    tester.widget<InkWell>(find.ancestor(of: find.text('2 phần ăn'), matching: find.byType(InkWell))).onTap!();
    await tester.pump(); // reduced motion: the total is already there, no tween to wait for
    expect(find.text('58.000đ'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed out: signs in and saves name and phone, then books without a second tap', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(fallback: fakeReservationsApi(fallback: fakeCatalogApi([bagJson()]))));
    await openBread(tester);

    await tester.tap(find.text('Đặt giữ 0đ'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập để giữ túi'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'an@example.com');
    await tester.tap(find.text('Gửi mã'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Mã trong email'), FakeAuthDataSource.validCode);
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Họ và tên'), 'Nguyễn Văn An');
    await tester.enterText(find.widgetWithText(TextFormField, 'Số điện thoại'), '0912345678');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(posts(api.requests), hasLength(1));
    expect(find.text('7K3M 9QXP'), findsOneWidget);
  });

  testWidgets('sold out while deciding: says so and shows the fresh stock', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(error: 'STOCK_UNAVAILABLE', fallback: fakeCatalogApi([bagJson()])),
    ));
    fakeAuth.token = 'saved-session';
    await openBread(tester);
    final detailLoads = api.requests.where((r) => r.path == '/catalog/bags/bag-1').length;

    await tester.tap(find.text('Đặt giữ 0đ'));
    await tester.pumpAndSettle();

    expect(find.text('Không còn đủ túi bạn chọn. Số túi còn lại vừa được cập nhật.'), findsOneWidget);
    expect(api.requests.where((r) => r.path == '/catalog/bags/bag-1').length, detailLoads + 1);
    expect(find.text('Đã giữ túi cho bạn'), findsNothing);
  });

  testWidgets('a retry after a dropped connection reuses the Idempotency-Key, so it cannot book twice', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(profile: _profile, fallback: fakeReservationsApi(fallback: fakeCatalogApi([bagJson()]))));
    fakeAuth.token = 'saved-session';
    await openBread(tester);

    api.offline = true;
    await tester.tap(find.text('Đặt giữ 0đ'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kiểm tra kết nối mạng'), findsOneWidget);

    api.offline = false;
    await tester.tap(find.text('Đặt giữ 0đ'));
    await tester.pumpAndSettle();

    final keys = posts(api.requests).map((r) => r.headers['Idempotency-Key']).toList();
    expect(keys, hasLength(2));
    expect(keys.toSet(), hasLength(1));
    expect(find.text('7K3M 9QXP'), findsOneWidget);
  });

  testWidgets('the daily limit is explained', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(error: 'DAILY_QUOTA_EXCEEDED', fallback: fakeCatalogApi([bagJson()])),
    ));
    fakeAuth.token = 'saved-session';
    await openBread(tester);

    await tester.tap(find.text('Đặt giữ 0đ'));
    await tester.pumpAndSettle();

    expect(find.text('Mỗi ngày bạn giữ được tối đa 3 túi.'), findsOneWidget);
  });
}
