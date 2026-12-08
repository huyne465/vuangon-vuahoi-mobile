import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/core/config/app_config.dart';
import 'package:vuangon_vuahoi/core/di/injection.dart';
import 'package:vuangon_vuahoi/core/error/failures.dart';
import 'package:vuangon_vuahoi/core/utils/formatters.dart';
import 'package:vuangon_vuahoi/features/reservations/data/models/reservation_model.dart';
import 'package:vuangon_vuahoi/features/reservations/presentation/reservation_labels.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/reservation_fixtures.dart';
import '../../helpers/test_di.dart';
import 'tickets_test.dart' show scrollAndTap, usePhoneScreen;

const _profile = {'fullName': 'Nguyễn Văn An', 'phone': '+84912345678'};

/// Opens the only ticket (tapping its card in Vé của tôi).
Future<FakeHttpAdapter> _open(
  WidgetTester tester,
  Map<String, dynamic> ticket,
  String chip, {
  bool payments = false,
  String? issueError,
  String? cancelError,
  Map<String, int> rescued = const {'bags': 0, 'saved': 0},
}) async {
  usePhoneScreen(tester);
  final api = await useFakeApi(fakeMeApi(
    profile: _profile,
    rescued: rescued,
    fallback: fakeReservationsApi(
      tickets: [ticket],
      payments: payments,
      issueError: issueError,
      cancelError: cancelError,
      fallback: fakeCatalogApi([]),
    ),
  ));
  sl<AppConfig>().paymentsOn.value = payments;
  fakeAuth.token = 'saved-session';
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: navBar, matching: find.text('Vé của tôi')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(chip));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  test('reservation parses the new fields, and old payloads without them', () {
    final j = ticketJson(
      status: 'refund_due',
      cancelledBy: 'store',
      cancelReason: 'sold_out',
      issue: {'status': 'rejected', 'note': 'Ảnh mờ'},
    );
    final r = ReservationModel.fromJson(j);
    expect((r.cancelledBy, r.cancelReason, r.issue?.status, r.issue?.note), ('store', 'sold_out', 'rejected', 'Ảnh mờ'));
    expect(r.isCancelledByStore, isTrue);

    final old = ReservationModel.fromJson(ticketJson()..remove('cancelledBy')..remove('cancelReason')..remove('issue'));
    expect((old.cancelledBy, old.cancelReason, old.issue), (null, null, null));
  });

  test('cancel and issue errors read in Vietnamese', () {
    expect(cancelError(const ServerFailure('x', code: 'CANCEL_NOT_ALLOWED')), 'Vé đã thanh toán không thể hủy.');
    for (final code in ['NOT_PICKED_UP', 'ISSUE_WINDOW_CLOSED', 'ISSUE_EXISTS', 'BAD_PHOTO', 'PAYLOAD_TOO_LARGE', 'BAD_REQUEST', 'SERVICE_UNAVAILABLE', 'RESERVATION_NOT_FOUND']) {
      expect(issueError(ServerFailure('x', code: code)), isNot(startsWith('Chưa gửi được.')), reason: code);
    }
  });

  group('paid ticket (payments on)', () {
    testWidgets('no cancel button; receipt says paid via VNPAY with the total, no pay-at-counter wording', (tester) async {
      final t = ticketJson(quantity: 2);
      await _open(tester, t, 'Đã giữ', payments: true);
      await tester.ensureVisible(find.text('Số lượng giữ'));
      expect(find.text('Hủy giữ túi'), findsNothing);
      expect(find.text('Bỏ giữ chỗ'), findsNothing);
      expect(find.text('Đã thanh toán qua VNPAY'), findsOneWidget);
      expect(find.text(formatVnd(t['totalPrice'] as int)), findsWidgets);
      expect(find.text('Thanh toán tại cửa hàng'), findsNothing);
      expect(find.textContaining('tại quán'), findsNothing);
    });

    testWidgets('pending payment: "Bỏ giữ chỗ" cancels the hold', (tester) async {
      final api = await _open(tester, ticketJson(status: 'pending_payment', holdEndsIn: const Duration(minutes: 10)), 'Chờ thanh toán', payments: true);
      await scrollAndTap(tester, find.text('Bỏ giữ chỗ'));
      await tester.tap(find.widgetWithText(FilledButton, 'Bỏ giữ chỗ'));
      await tester.pumpAndSettle();
      expect(api.requests.any((r) => r.path.endsWith('/cancel')), isTrue);
      expect(find.text('Đã hủy giữ túi'), findsOneWidget);
    });

    testWidgets('CANCEL_NOT_ALLOWED is explained', (tester) async {
      await _open(tester, ticketJson(status: 'pending_payment', holdEndsIn: const Duration(minutes: 10)), 'Chờ thanh toán',
          payments: true, cancelError: 'CANCEL_NOT_ALLOWED');
      await scrollAndTap(tester, find.text('Bỏ giữ chỗ'));
      await tester.tap(find.widgetWithText(FilledButton, 'Bỏ giữ chỗ'));
      await tester.pumpAndSettle();
      expect(find.text('Vé đã thanh toán không thể hủy.'), findsOneWidget);
    });
  });

  group('store cancelled', () {
    for (final (status, refund) in [('refund_due', 'Đang hoàn tiền'), ('refunded', 'Đã hoàn tiền')]) {
      for (final (reason, text) in [('sold_out', 'Quán đã hết túi'), ('closed', 'Quán đóng cửa'), ('other', 'Lý do khác')]) {
        testWidgets('$status / $reason', (tester) async {
          await _open(tester, ticketJson(status: status, cancelledBy: 'store', cancelReason: reason), 'Quán đã hủy', payments: true);
          expect(find.text('Quán đã hủy đơn'), findsOneWidget);
          expect(find.text('$text · $refund'), findsOneWidget);
          expect(find.text('Hủy giữ túi'), findsNothing);
        });
      }
    }
  });

  group('report an issue', () {
    final picked = ticketJson(status: 'picked_up', pickedUpAgo: const Duration(minutes: 30));

    testWidgets('within 2h: button and hint', (tester) async {
      await _open(tester, picked, 'Đã nhận');
      expect(find.text('Báo lỗi túi'), findsOneWidget);
      expect(find.text('Báo lỗi trong vòng 2 giờ sau khi nhận túi'), findsOneWidget);
    });

    testWidgets('after 2h, or already reported: no button', (tester) async {
      await _open(tester, ticketJson(status: 'picked_up', pickedUpAgo: const Duration(hours: 3)), 'Đã nhận');
      expect(find.text('Báo lỗi túi'), findsNothing);
    });

    for (final (status, note, line) in [
      ('pending', null, 'Đã gửi báo lỗi · đang chờ duyệt'),
      ('approved', null, 'Báo lỗi được duyệt · đã hoàn tiền'),
      ('rejected', 'Ảnh không rõ', 'Báo lỗi không được duyệt: Ảnh không rõ'),
    ]) {
      testWidgets('issue $status shows its line and no button', (tester) async {
        await _open(tester, ticketJson(status: 'picked_up', issue: {'status': status, 'note': note}), 'Đã nhận');
        expect(find.text(line), findsOneWidget);
        expect(find.text('Báo lỗi túi'), findsNothing);
      });
    }

    testWidgets('photo and description are required; sending shows the pending line on the ticket', (tester) async {
      final api = await _open(tester, picked, 'Đã nhận');
      await scrollAndTap(tester, find.text('Báo lỗi túi'));
      expect(find.text('Gửi'), findsOneWidget);

      await tester.tap(find.text('Gửi'));
      await tester.pumpAndSettle();
      expect(find.text('Thêm ảnh túi để gửi.'), findsOneWidget);
      expect(find.text('Nhập mô tả lỗi.'), findsOneWidget);
      expect(api.requests.any((r) => r.path.endsWith('/issue')), isFalse);

      await tester.tap(find.text('Thêm ảnh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chọn từ thư viện'));
      await tester.pumpAndSettle();
      expect(fakePhotoPicker.sources, isNotEmpty);
      await tester.enterText(find.byType(TextField), 'Bánh bị ướt');
      await tester.tap(find.text('Gửi'));
      await tester.pumpAndSettle();

      expect(api.requests.any((r) => r.path.endsWith('/issue') && r.method == 'POST'), isTrue);
      expect(find.text('Đã gửi báo lỗi · đang chờ duyệt'), findsOneWidget); // back on the ticket, refreshed
      expect(find.text('Báo lỗi túi'), findsNothing);
    });

    testWidgets('a server error is explained and the form stays', (tester) async {
      await _open(tester, picked, 'Đã nhận', issueError: 'ISSUE_WINDOW_CLOSED');
      await scrollAndTap(tester, find.text('Báo lỗi túi'));
      await tester.tap(find.text('Thêm ảnh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chọn từ thư viện'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Bánh bị ướt');
      await tester.tap(find.text('Gửi'));
      await tester.pumpAndSettle();
      expect(find.text('Đã quá 2 giờ sau khi nhận túi nên không báo lỗi được nữa.'), findsOneWidget);
      expect(find.text('Gửi'), findsOneWidget);
    });
  });

  testWidgets('rescued card shows /me.rescued on Vé của tôi', (tester) async {
    usePhoneScreen(tester);
    await _open(tester, ticketJson(), 'Đã giữ', rescued: {'bags': 5, 'saved': 90000});
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Bạn đã cứu 5 túi'), findsOneWidget);
    expect(find.text('Tiết kiệm ${formatVnd(90000)}'), findsOneWidget);
  });

  testWidgets('ticket fits a small phone with large text (paid, issue button, status line)', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await useFakeApi(fakeMeApi(
      profile: _profile,
      rescued: const {'bags': 4, 'saved': 120000},
      fallback: fakeReservationsApi(
        tickets: [ticketJson(status: 'picked_up', pickedUpAgo: const Duration(minutes: 5))],
        fallback: fakeCatalogApi([]),
      ),
    ));
    fakeAuth.token = 'saved-session';
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: navBar, matching: find.text('Vé của tôi')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Đã nhận'), 200, scrollable: find.byType(Scrollable).first);
    await scrollClearOfNavBar(tester, find.byType(Scrollable).first, find.text('Đã nhận'));
    await tester.tap(find.text('Đã nhận'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Báo lỗi túi'));
    expect(tester.takeException(), isNull);
    expect(find.text('Gửi'), findsOneWidget);
  });
}
