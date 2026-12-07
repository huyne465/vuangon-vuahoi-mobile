import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/entities/bag.dart';
import 'package:vuangon_vuahoi/features/reservations/domain/entities/reservation.dart';
import 'package:vuangon_vuahoi/features/reservations/domain/pickup_reminders.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/reservation_fixtures.dart';
import '../../helpers/test_di.dart';

final _now = DateTime.utc(2026, 12, 8, 10);

Reservation _ticket(String id, {Duration startsIn = const Duration(hours: 3), String status = 'reserved'}) => Reservation(
      id: id,
      code: '7K3M9QXP',
      status: status,
      quantity: 1,
      unitPrice: 29000,
      totalPrice: 29000,
      pickupStart: _now.add(startsIn),
      pickupEnd: _now.add(startsIn + const Duration(hours: 2)),
      bagId: 'bag-1',
      bagName: 'Túi bánh mì',
      imageMd: '',
      store: const Store(id: 's', name: 'Tiệm Lúa', address: '1 Lê Lợi'),
    );

void main() {
  group('planner', () {
    test('a held ticket gets one reminder exactly 30 minutes before pickup, with the copy', () {
      final plan = planReminder(_ticket('res-1', startsIn: const Duration(minutes: 31)), _now)!;
      expect(plan.at, _now.add(const Duration(minutes: 1)));
      expect(plan.title, 'Sắp tới giờ nhận túi');
      expect(plan.body, 'Túi bánh mì ở Tiệm Lúa, nhận từ 17:31. Mở vé để lấy mã QR.');
      expect(plan.reservationId, 'res-1');
    });

    test('cancelled, started, and too-soon tickets get none', () {
      expect(planReminder(_ticket('a', status: 'cancelled'), _now), isNull);
      expect(planReminder(_ticket('b', startsIn: const Duration(minutes: -5)), _now), isNull);
      expect(planReminder(_ticket('c', startsIn: const Duration(minutes: 30)), _now), isNull);
      expect(planReminder(_ticket('d', startsIn: const Duration(minutes: 29)), _now), isNull);
    });

    test('ids are stable, positive 31-bit and distinct', () {
      final ids = [for (var i = 0; i < 500; i++) reminderId('3f2c9a10-0000-4000-8000-${i.toString().padLeft(12, '0')}')];
      expect(ids.toSet(), hasLength(500));
      expect(ids.every((i) => i > 0 && i <= 0x7fffffff), isTrue);
      expect(reminderId('res-1'), reminderId('res-1'));
    });

    test('planning a list skips tickets without a reminder; unlisted ids are stale', () {
      final plans = planReminders([_ticket('a'), _ticket('b', status: 'cancelled'), _ticket('c')], _now);
      expect(plans.map((p) => p.reservationId), ['a', 'c']);
      final gone = reminderId('gone');
      expect(staleReminderIds([plans.first.id, gone], plans.skip(1)), {plans.first.id, gone});
      expect(staleReminderIds([plans.first.id], plans), isEmpty);
    });
  });

  group('in the app', () {
    Future<void> openApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();
    }

    const profile = {'fullName': 'Nguyễn Văn An', 'phone': '+84912345678'};

    testWidgets('booking schedules one reminder and asks for permission', (tester) async {
      await useFakeApi(fakeMeApi(profile: profile, fallback: fakeReservationsApi(fallback: fakeCatalogApi([bagJson()]))));
      fakeAuth.token = 'saved-session';
      await openApp(tester);
      fakeReminders.scheduled.clear();

      await tester.tap(find.text('Túi bánh mì cuối ngày'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đặt giữ 0đ'));
      await tester.pumpAndSettle();

      expect(fakeReminders.scheduled.keys, ['res-1']);
      expect(fakeReminders.permissionRequests, 1);
    });

    testWidgets('cancelling removes the reminder', (tester) async {
      await useFakeApi(fakeMeApi(
        profile: profile,
        fallback: fakeReservationsApi(tickets: [ticketJson()], fallback: fakeCatalogApi([])),
      ));
      fakeAuth.token = 'saved-session';
      await openApp(tester);
      expect(fakeReminders.scheduled.keys, ['res-1']); // synced when the app opened

      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Vé của tôi')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('1 túi'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Hủy giữ túi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hủy giữ túi'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hủy giữ túi'));
      await tester.pumpAndSettle();

      expect(fakeReminders.scheduled, isEmpty);
    });

    testWidgets('opening the app syncs from the server list, dropping stale reminders', (tester) async {
      await useFakeApi(fakeMeApi(
        profile: profile,
        fallback: fakeReservationsApi(
          tickets: [ticketJson(id: 'res-1'), ticketJson(id: 'res-2', status: 'cancelled')],
          fallback: fakeCatalogApi([]),
        ),
      ));
      fakeReminders.scheduled['old-phone'] = planReminder(_ticket('old-phone'), DateTime.now())!;
      fakeAuth.token = 'saved-session';
      await openApp(tester);

      expect(fakeReminders.scheduled.keys, ['res-1']);
    });

    testWidgets('signing out clears every reminder', (tester) async {
      await useFakeApi(fakeMeApi(
        profile: profile,
        fallback: fakeReservationsApi(tickets: [ticketJson()], fallback: fakeCatalogApi([])),
      ));
      fakeAuth.token = 'saved-session';
      await openApp(tester);
      expect(fakeReminders.scheduled, isNotEmpty);

      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Tài khoản')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng xuất'));
      await tester.pumpAndSettle();

      expect(fakeReminders.scheduled, isEmpty);
    });

    testWidgets('tapping a reminder opens that ticket', (tester) async {
      await useFakeApi(fakeMeApi(
        profile: profile,
        fallback: fakeReservationsApi(tickets: [ticketJson()], fallback: fakeCatalogApi([])),
      ));
      fakeAuth.token = 'saved-session';
      await openApp(tester);

      fakeReminders.onOpen!('res-1');
      await tester.pumpAndSettle();

      expect(find.text('7K3M 9QXP'), findsOneWidget);
    });
  });
}
