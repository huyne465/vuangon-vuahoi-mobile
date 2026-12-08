import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/widgets/status_message.dart';

void main() {
  // Regression: inside a Scaffold body (loose width) the message shrank to its
  // widest line and hugged the left edge whenever the lines were short.
  testWidgets('a short empty-state message sits in the middle of the screen', (tester) async {
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(360, 800),
      builder: (_, _) => const MaterialApp(
        home: Scaffold(body: StatusMessage(icon: Icons.inbox, title: 'Trống', body: 'Ngắn')),
      ),
    ));
    final mid = tester.getSize(find.byType(Scaffold)).width / 2;
    expect(tester.getCenter(find.text('Trống')).dx, moreOrLessEquals(mid, epsilon: 1));
    expect(tester.getCenter(find.text('Ngắn')).dx, moreOrLessEquals(mid, epsilon: 1));
  });
}
