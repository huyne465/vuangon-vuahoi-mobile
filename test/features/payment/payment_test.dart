import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:vuangon_vuahoi/app.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/reservation_fixtures.dart';
import '../../helpers/test_di.dart';

const _profile = {'fullName': 'Nguyễn Văn An', 'phone': '+84912345678'};

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Future<void> bookBread(WidgetTester tester) async {
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Túi bánh mì cuối ngày'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Giữ túi & thanh toán'));
  await tester.pumpAndSettle();
}

/// Lets the confirmation checks (every 2 s, 15 tries) run out.
Future<void> waitForConfirmation(WidgetTester tester) async {
  for (var i = 0; i < 16; i++) {
    await tester.pump(const Duration(seconds: 2));
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('payments on: booking opens VNPay; once paid, the ticket shows its QR', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(payments: true, fallback: fakeCatalogApi([bagJson()])),
    ));
    fakeAuth.token = 'saved-session';
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Túi bánh mì cuối ngày'));
    await tester.pumpAndSettle();

    expect(find.text('Thanh toán qua VNPAY'), findsOneWidget);
    expect(find.text('Thanh toán qua VNPAY trong 5 phút để giữ túi · Không thu tiền tại quầy'), findsOneWidget);
    expect(find.text('Mỗi lần giữ tối đa 3 túi'), findsOneWidget);
    expect(find.text('Ảnh minh họa, món thật tùy theo đồ còn trong ngày'), findsOneWidget);
    expect(find.text('Hủy giữ túi miễn phí trước giờ nhận'), findsNothing);
    await tester.tap(find.text('Giữ túi & thanh toán'));
    await tester.pumpAndSettle();

    expect(api.requests.where((r) => r.path == '/payments/res-1/checkout'), hasLength(1));
    await tester.tap(find.text('Giả lập VNPay xong'));
    await tester.pumpAndSettle();

    expect(find.text('Đã giữ túi cho bạn'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
  });

  testWidgets('no confirmation yet: says so, and paying again opens a new VNPay page', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(payments: true, paid: false, fallback: fakeCatalogApi([bagJson()])),
    ));
    fakeAuth.token = 'saved-session';
    await bookBread(tester);

    await tester.tap(find.text('Giả lập VNPay xong'));
    await waitForConfirmation(tester);
    expect(find.text('Chưa nhận được xác nhận thanh toán'), findsOneWidget);

    await tester.tap(find.text('Thanh toán lại'));
    await tester.pumpAndSettle();
    expect(api.requests.where((r) => r.path == '/payments/res-1/checkout'), hasLength(2));
    expect(find.text('Giả lập VNPay xong'), findsOneWidget);
  });

  testWidgets('leaving the payment for later shows the held ticket, which can be paid from there', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(payments: true, paid: false, fallback: fakeCatalogApi([bagJson()])),
    ));
    fakeAuth.token = 'saved-session';
    await bookBread(tester);
    await tester.tap(find.text('Giả lập VNPay xong'));
    await waitForConfirmation(tester);

    await tester.tap(find.text('Xem vé'));
    await tester.pumpAndSettle();
    expect(find.text('Đang giữ chỗ chờ thanh toán'), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);

    await tester.ensureVisible(find.text('Thanh toán 29.000đ'));
    await tester.tap(find.text('Thanh toán 29.000đ'));
    await tester.pumpAndSettle();
    expect(api.requests.where((r) => r.path == '/payments/res-1/checkout'), hasLength(2));
  });

  testWidgets('a ticket no longer waiting for payment says so instead of opening VNPay', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(payments: true, checkoutError: 'PAYMENT_NOT_ALLOWED', fallback: fakeCatalogApi([bagJson()])),
    ));
    fakeAuth.token = 'saved-session';
    await bookBread(tester);

    expect(find.text('Chưa mở được cổng thanh toán'), findsOneWidget);
    expect(find.text('Vé này không còn chờ thanh toán, có thể đã hết hạn giữ chỗ.'), findsOneWidget);
  });

  testWidgets('payments off: the booking button keeps "Đặt giữ 0đ" and pay-at-store wording', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(profile: _profile, fallback: fakeReservationsApi(fallback: fakeCatalogApi([bagJson()]))));
    fakeAuth.token = 'saved-session';
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Túi bánh mì cuối ngày'));
    await tester.pumpAndSettle();

    expect(find.text('Đặt giữ 0đ'), findsOneWidget);
    expect(find.text('Thanh toán tại quán'), findsOneWidget);
    expect(find.text('Thanh toán tại cửa hàng khi nhận túi · Không thu tiền trước'), findsOneWidget);
    expect(find.text('Mỗi lần giữ tối đa 3 túi'), findsOneWidget);
  });

  testWidgets('the payment page shows the sandbox note and a countdown that stops at zero', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(payments: true, fallback: fakeCatalogApi([bagJson()])),
    ));
    fakeAuth.token = 'saved-session';
    await bookBread(tester);

    expect(find.textContaining('môi trường thử nghiệm (sandbox) của VNPAY'), findsOneWidget);
    expect(find.textContaining('không có tiền thật bị trừ'), findsOneWidget);
    expect(find.textContaining('Còn 04:5'), findsOneWidget); // fake hold: 5 minutes
    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('Còn 04:5'), findsNothing);
    expect(find.textContaining('Còn 04:4'), findsOneWidget);
    await tester.pump(const Duration(minutes: 6));
    expect(find.text('Hết thời gian giữ túi'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Hết thời gian giữ túi'), findsOneWidget);
  });

  testWidgets('the payment result fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(payments: true, paid: false, fallback: fakeCatalogApi([bagJson()])),
    ));
    fakeAuth.token = 'saved-session';
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Còn 6 túi'), 200, scrollable: mainList); // below the Discover header
    await scrollClearOfNavBar(tester, mainList, find.text('Còn 6 túi'));
    await tester.tap(find.text('Còn 6 túi'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Giữ túi & thanh toán'));
    await tester.tap(find.text('Giữ túi & thanh toán'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Giả lập VNPay xong'));
    await waitForConfirmation(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Thanh toán lại'), findsOneWidget);
  });
}
