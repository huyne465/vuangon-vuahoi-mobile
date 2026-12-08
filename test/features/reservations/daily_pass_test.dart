import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/utils/formatters.dart';
import 'package:vuangon_vuahoi/features/reservations/presentation/widgets/daily_pass_card.dart';
import 'package:vuangon_vuahoi/features/reservations/presentation/widgets/stamp_slam.dart';

Widget _card(int rescued, {int saved = 0, double width = 360}) => ScreenUtilInit(
      designSize: const Size(360, 800),
      builder: (_, _) => MaterialApp(
        home: Scaffold(body: Center(child: SizedBox(width: width, child: DailyPassCard(held: rescued, saved: saved)))),
      ),
    );

List<bool> _slams(WidgetTester tester) =>
    tester.widgetList<StampSlam>(find.byType(StampSlam)).map((s) => s.animate).toList();

void main() {
  group('rescued card', () {
    testWidgets('says how many bags were rescued and what they saved', (tester) async {
      await tester.pumpWidget(_card(2, saved: 45000));
      expect(find.text('TÚI ĐÃ CỨU'), findsOneWidget);
      expect(find.text('Bạn đã cứu 2 túi'), findsOneWidget);
      expect(find.text('Tiết kiệm ${formatVnd(45000)}'), findsOneWidget);
      expect(find.byType(StampSlam), findsNWidgets(2));
    });

    testWidgets('none yet: invites the first one, no stamps', (tester) async {
      await tester.pumpWidget(_card(0));
      expect(find.text('Cứu túi đầu tiên tối nay'), findsOneWidget);
      expect(find.byType(StampSlam), findsNothing);
    });

    testWidgets('the 3 holes cycle: bag 4 starts a new card with one stamp', (tester) async {
      await tester.pumpWidget(_card(3));
      expect(find.byType(StampSlam), findsNWidgets(3));
      await tester.pumpWidget(_card(4));
      await tester.pumpAndSettle();
      expect(find.text('Bạn đã cứu 4 túi'), findsOneWidget);
      expect(find.byType(StampSlam), findsNWidgets(1));
    });

    testWidgets('the holes shrink to fit a narrow card (e.g. inside the onboarding demo)', (tester) async {
      await tester.pumpWidget(_card(2, width: 200));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull); // no RenderFlex overflow
    });

    testWidgets('stamps already there stay still; a new one slams down, also on a new card', (tester) async {
      await tester.pumpWidget(_card(1));
      expect(_slams(tester), [false]);

      await tester.pumpWidget(_card(2)); // a pickup reloaded the list
      expect(_slams(tester), [false, true]);
      await tester.pumpAndSettle();

      await tester.pumpWidget(_card(3));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_card(4));
      expect(_slams(tester), [true]); // the first stamp of the new card
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
