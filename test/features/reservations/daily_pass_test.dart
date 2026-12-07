import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/features/reservations/data/models/reservation_model.dart';
import 'package:vuangon_vuahoi/features/reservations/domain/entities/reservation.dart';
import 'package:vuangon_vuahoi/features/reservations/presentation/widgets/daily_pass_card.dart';
import 'package:vuangon_vuahoi/features/reservations/presentation/widgets/stamp_slam.dart';

import '../../helpers/reservation_fixtures.dart';

/// 20:00 on 7 Dec in Vietnam (UTC+7).
final _now = DateTime.utc(2026, 12, 7, 13);

Reservation _ticket(String status, {int quantity = 1, required DateTime pickupStart}) => ReservationModel.fromJson({
      ...ticketJson(status: status, quantity: quantity),
      'pickupStart': pickupStart.toIso8601String(),
      'pickupEnd': pickupStart.add(const Duration(hours: 1)).toIso8601String(),
    });

Widget _card(int held) => ScreenUtilInit(
      designSize: const Size(360, 800),
      builder: (_, _) => MaterialApp(home: Scaffold(body: DailyPassCard(held: held))),
    );

List<bool> _slams(WidgetTester tester) =>
    tester.widgetList<StampSlam>(find.byType(StampSlam)).map((s) => s.animate).toList();

void main() {
  group('bagsHeldToday counts like the API', () {
    test('held, awaiting payment, picked up and missed bags count, with their quantities', () {
      final later = _now.add(const Duration(hours: 2));
      expect(
        bagsHeldToday([
          _ticket('reserved', quantity: 2, pickupStart: later),
          _ticket('pending_payment', pickupStart: later),
          _ticket('picked_up', pickupStart: _now.subtract(const Duration(hours: 3))),
          _ticket('no_show', pickupStart: _now.subtract(const Duration(hours: 5))),
        ], _now),
        5,
      );
    });

    test('cancelled, expired and refunded tickets give the bags back', () {
      final later = _now.add(const Duration(hours: 2));
      expect(
        bagsHeldToday([
          for (final s in ['cancelled', 'expired', 'refund_due']) _ticket(s, quantity: 2, pickupStart: later),
        ], _now),
        0,
      );
    });

    test('the day is the Vietnam calendar day of the pickup', () {
      expect(bagsHeldToday([_ticket('reserved', pickupStart: DateTime.utc(2026, 12, 7, 16, 59))], _now), 1); // 23:59
      expect(bagsHeldToday([_ticket('reserved', pickupStart: DateTime.utc(2026, 12, 7, 17, 1))], _now), 0); // 00:01 next day
      expect(bagsHeldToday([_ticket('reserved', pickupStart: DateTime.utc(2026, 12, 6, 17, 0))], _now), 1); // 00:00 today
    });
  });

  group('DailyPassCard', () {
    testWidgets('says how many bags are left today', (tester) async {
      await tester.pumpWidget(_card(2));
      expect(find.text('Còn 1 túi hôm nay'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
      expect(find.byType(StampSlam), findsNWidgets(2));

      await tester.pumpWidget(_card(3));
      await tester.pumpAndSettle();
      expect(find.text('Đủ 3 túi hôm nay'), findsOneWidget);
      expect(find.text('Mai giữ tiếp được 3 túi mới.'), findsOneWidget);
    });

    testWidgets('the holes shrink to fit a narrow card (e.g. inside the onboarding demo)', (tester) async {
      await tester.pumpWidget(ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => const MaterialApp(
          home: Scaffold(body: Center(child: SizedBox(width: 200, child: DailyPassCard(held: 2)))),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull); // no RenderFlex overflow
    });

    testWidgets('stamps already there stay still; a new one slams down; a cancel lifts one off quietly', (tester) async {
      await tester.pumpWidget(_card(1));
      expect(_slams(tester), [false]);

      await tester.pumpWidget(_card(2)); // a booking reloaded the list
      expect(_slams(tester), [false, true]);
      await tester.pumpAndSettle();

      await tester.pumpWidget(_card(1)); // cancelled
      await tester.pumpAndSettle();
      expect(_slams(tester), [false]);
      expect(tester.takeException(), isNull);
    });
  });
}
