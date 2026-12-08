import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/core/utils/formatters.dart';

import 'package:vuangon_vuahoi/features/reservations/presentation/widgets/pickup_countdown.dart';
import 'package:vuangon_vuahoi/features/reservations/presentation/widgets/ticket_stamp.dart';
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

/// Scrolls the ticket page to [finder], then taps it.
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openTickets(WidgetTester tester) async {
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Vé của tôi')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('signed out: asks to sign in and leads to the account tab', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(fallback: fakeReservationsApi(fallback: fakeCatalogApi([]))));
    await openTickets(tester);

    expect(find.text('Đăng nhập để xem vé'), findsOneWidget);
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập để giữ túi'), findsOneWidget);
  });

  testWidgets('no tickets yet: says so and points to the bags', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(profile: _profile, fallback: fakeReservationsApi(fallback: fakeCatalogApi([]))));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);

    expect(find.text('Chưa có vé nào'), findsOneWidget);
  });

  testWidgets('upcoming tickets come first; a ticket opens with its QR and backup code', (tester) async {
    usePhoneScreen(tester);
    final upcoming = ticketJson(id: 'res-1', quantity: 2);
    final cancelled = ticketJson(id: 'res-2', code: 'ABCDEFGH', status: 'cancelled');
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(tickets: [cancelled, upcoming], fallback: fakeCatalogApi([])),
    ));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);

    // The rescued card leads the list (its count is covered in daily_pass_test.dart).
    expect(tester.getTopLeft(find.text('TÚI ĐÃ CỨU')).dy, lessThan(tester.getTopLeft(find.text('Sắp tới')).dy));
    expect(tester.getTopLeft(find.text('Sắp tới')).dy, lessThan(tester.getTopLeft(find.text('Đã qua')).dy));
    expect(find.text('Đã hủy'), findsOneWidget);

    await tester.tap(find.textContaining('2 túi'));
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('7K3M 9QXP'), findsOneWidget);
    final start = DateTime.parse(upcoming['pickupStart'] as String);
    expect(find.textContaining(vnRange(start, DateTime.parse(upcoming['pickupEnd'] as String))), findsOneWidget);
    expect(find.text('Hủy được đến ${vnHm(start)}'), findsOneWidget);
  });

  testWidgets('cancelling asks first, then the ticket and the list show it cancelled', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(tickets: [ticketJson(quantity: 2)], fallback: fakeCatalogApi([])),
    ));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);
    await tester.tap(find.textContaining('2 túi'));
    await tester.pumpAndSettle();
    expect(tester.widget<TicketStamp>(find.byType(TicketStamp)).animate, isFalse); // from the list: no slam

    await scrollAndTap(tester, find.text('Hủy giữ túi'));
    expect(find.text('Quán sẽ mở bán lại 2 túi này cho người khác.'), findsOneWidget);
    await tester.tap(find.text('Không'));
    await tester.pumpAndSettle();
    expect(api.requests.where((r) => r.path.endsWith('/cancel')), isEmpty);

    await scrollAndTap(tester, find.text('Hủy giữ túi'));
    await tester.tap(find.widgetWithText(FilledButton, 'Hủy giữ túi'));
    await tester.pumpAndSettle();

    expect(api.requests.where((r) => r.path.endsWith('/cancel')), hasLength(1));
    expect(find.text('Đã hủy giữ túi'), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Hủy giữ túi'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Đã hủy'), findsOneWidget); // the list reloaded after the cancel
  });

  testWidgets('too late to cancel: says why', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(
        tickets: [ticketJson()],
        cancelError: 'CANCEL_WINDOW_CLOSED',
        fallback: fakeCatalogApi([]),
      ),
    ));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);
    await tester.tap(find.textContaining('1 túi'));
    await tester.pumpAndSettle();

    await scrollAndTap(tester, find.text('Hủy giữ túi'));
    await tester.tap(find.widgetWithText(FilledButton, 'Hủy giữ túi'));
    await tester.pumpAndSettle();

    expect(find.text('Đã tới giờ nhận túi nên không hủy được nữa.'), findsOneWidget);
  });

  testWidgets('pickup already started: no cancel button', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(
        tickets: [ticketJson(startsIn: const Duration(minutes: -10))],
        fallback: fakeCatalogApi([]),
      ),
    ));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);
    await tester.tap(find.textContaining('1 túi'));
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Hủy giữ túi'), findsNothing);
  });

  testWidgets('picked up: "Đã nhận" in the list, "Đã nhận túi" on the ticket, no QR and no cancel', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(
        tickets: [ticketJson(status: 'picked_up', startsIn: const Duration(hours: 3))],
        fallback: fakeCatalogApi([]),
      ),
    ));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);
    expect(find.text('Đã nhận'), findsOneWidget);
    expect(find.text('Sắp tới'), findsNothing); // not upcoming any more

    await tester.tap(find.text('Đã nhận'));
    await tester.pumpAndSettle();
    expect(find.text('Đã nhận túi'), findsOneWidget);
    expect(find.text('ĐÃ NHẬN'), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Hủy giữ túi'), findsNothing);
  });

  testWidgets('no show: muted "Không đến nhận" chip, expired ticket, no QR and no cancel', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(
        tickets: [ticketJson(status: 'no_show', startsIn: const Duration(hours: -5))],
        fallback: fakeCatalogApi([]),
      ),
    ));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);
    expect(find.text('Không đến nhận'), findsOneWidget);

    await tester.tap(find.text('Không đến nhận'));
    await tester.pumpAndSettle();
    expect(find.text('Bạn đã không đến nhận túi'), findsOneWidget);
    expect(find.text('Vé đã hết hạn.'), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Hủy giữ túi'), findsNothing);
  });

  Future<void> openOnly(WidgetTester tester, Map<String, dynamic> ticket) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(tickets: [ticket], fallback: fakeCatalogApi([])),
    ));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);
  }

  testWidgets('pending payment: chip, hold deadline, no QR, cancel allowed', (tester) async {
    await openOnly(tester, ticketJson(status: 'pending_payment', holdEndsIn: const Duration(minutes: 10)));
    expect(find.text('Chờ thanh toán'), findsOneWidget);
    await tester.tap(find.text('Chờ thanh toán'));
    await tester.pumpAndSettle();
    expect(find.text('Đang giữ chỗ chờ thanh toán'), findsOneWidget);
    expect(find.textContaining('Thanh toán trước'), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Bỏ giữ chỗ'), findsOneWidget);
    expect(find.text('Hủy giữ túi'), findsNothing);
  });

  for (final (status, chip, head, line) in [
    ('expired', 'Hết hạn giữ chỗ', 'Hết hạn giữ chỗ', 'Bạn chưa thanh toán kịp, túi đã được mở bán lại.'),
    ('refund_due', 'Chờ hoàn tiền', 'Đang hoàn tiền', 'Thanh toán đến sau khi hết hạn giữ chỗ. Bạn sẽ được hoàn tiền.'),
    ('brand_new', 'Không xác định', 'Trạng thái vé chưa rõ', 'Cập nhật ứng dụng để xem trạng thái vé này.'),
  ]) {
    testWidgets('$status: chip, header, no QR, no cancel', (tester) async {
      await openOnly(tester, ticketJson(status: status));
      await tester.tap(find.text(chip));
      await tester.pumpAndSettle();
      expect(find.text(head), findsOneWidget);
      expect(find.text(line), findsOneWidget);
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Hủy giữ túi'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a bag booked in Khám phá shows up in Vé của tôi', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(fallback: fakeCatalogApi([bagJson()])),
    ));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);
    expect(find.text('Chưa có vé nào'), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Khám phá')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Túi bánh mì cuối ngày'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đặt giữ 0đ'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Vé của tôi')));
    await tester.pumpAndSettle();

    expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
  });

  Future<void> openTicket(WidgetTester tester, Map<String, dynamic> ticket, String chip) async {
    await openOnly(tester, ticket);
    await tester.tap(find.text(chip));
    await tester.pumpAndSettle();
  }

  /// The digits of the countdown tiles, in order.
  List<String> digits(WidgetTester tester) => [
        for (final t in tester.widgetList<Text>(find.descendant(of: find.byType(PickupCountdown), matching: find.byType(Text))))
          if (RegExp(r'^\d$').hasMatch(t.data ?? '')) t.data!,
      ];

  testWidgets('countdown shows for a future ticket and ticks every second', (tester) async {
    await openTicket(tester, ticketJson(startsIn: const Duration(hours: 2, minutes: 5)), 'Đã giữ');
    expect(find.text('CHỜ CA MỞ NHẬN'), findsOneWidget);
    expect(find.text('GIỜ'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Còn 2 giờ')), findsOneWidget);
    final before = digits(tester);
    expect(before, hasLength(6));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    expect(digits(tester), isNot(before));
  });

  testWidgets('countdown flips to "Đang mở nhận" when pickup starts', (tester) async {
    await openTicket(tester, ticketJson(startsIn: const Duration(seconds: 2)), 'Đã giữ');
    expect(find.text('CHỜ CA MỞ NHẬN'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('Đang mở nhận'), findsOneWidget);
    expect(find.text('CHỜ CA MỞ NHẬN'), findsNothing);
  });

  testWidgets('no countdown for a started or cancelled ticket', (tester) async {
    await openTicket(tester, ticketJson(startsIn: const Duration(minutes: -10)), 'Đã giữ');
    expect(find.byType(PickupCountdown), findsNothing);
  });

  testWidgets('no countdown for a cancelled ticket', (tester) async {
    await openTicket(tester, ticketJson(status: 'cancelled'), 'Đã hủy');
    expect(find.byType(PickupCountdown), findsNothing);
  });

  testWidgets('nothing to pay on a cancelled or missed ticket: no receipt', (tester) async {
    await openTicket(tester, ticketJson(status: 'cancelled'), 'Đã hủy');
    expect(find.text('Thanh toán tại cửa hàng'), findsNothing);
    expect(find.textContaining('Bạn không cần thanh toán trước'), findsNothing);
  });

  testWidgets('receipt shows unit price, quantity and the total to pay at the counter', (tester) async {
    await openTicket(tester, ticketJson(quantity: 2), 'Đã giữ');
    await tester.ensureVisible(find.text('Số lượng giữ'));
    expect(find.text('Đơn giá ưu đãi'), findsOneWidget);
    expect(find.text('2 phần'), findsOneWidget);
    expect(find.text('Thanh toán tại cửa hàng'), findsOneWidget);
    expect(find.textContaining('Bạn không cần thanh toán trước'), findsOneWidget);
    expect(find.textContaining('tại quán khi nhận túi'), findsWidgets);
  });

  testWidgets('route card shows the pickup window and "Chỉ đường" with coordinates', (tester) async {
    await openTicket(tester, ticketJson(), 'Đã giữ');
    await tester.ensureVisible(find.textContaining('Quầy nhận túi', findRichText: true));
    expect(find.textContaining('Nhận lúc', findRichText: true), findsOneWidget);
    expect(find.text('Chỉ đường'), findsOneWidget);
  });

  testWidgets('route card hides "Chỉ đường" when the store has no coordinates', (tester) async {
    final ticket = ticketJson();
    ticket['store'] = {...(ticket['store'] as Map<String, dynamic>), 'lat': null, 'lng': null};
    await openTicket(tester, ticket, 'Đã giữ');
    expect(find.textContaining('Quầy nhận túi', findRichText: true, skipOffstage: false), findsOneWidget);
    expect(find.text('Chỉ đường', skipOffstage: false), findsNothing);
  });

  testWidgets('list and ticket fit a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136); // 320×568
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(
        tickets: [ticketJson(id: 'res-2', status: 'cancelled'), ticketJson()],
        fallback: fakeCatalogApi([]),
      ),
    ));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);
    expect(tester.takeException(), isNull);

    // Below today's stamp card on a phone this small: scroll the lazy list until the ticket is built.
    await tester.scrollUntilVisible(find.text('Đã giữ'), 200, scrollable: find.byType(Scrollable).first);
    await scrollAndTap(tester, find.text('Đã giữ'));
    expect(tester.takeException(), isNull);
    await scrollAndTap(tester, find.text('Hủy giữ túi')); // reachable by scrolling
    expect(find.text('Hủy giữ túi?'), findsOneWidget);
  });

  testWidgets('list and ticket fit a large phone', (tester) async {
    tester.view.physicalSize = const Size(1290, 2796); // 430×932, iPhone Pro Max
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(tickets: [ticketJson()], fallback: fakeCatalogApi([])),
    ));
    fakeAuth.token = 'saved-session';
    await openTickets(tester);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Đã giữ'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(QrImageView), findsOneWidget);
  });
}
