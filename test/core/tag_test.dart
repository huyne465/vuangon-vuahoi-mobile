import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/constants/themes/app_theme.dart';
import 'package:vuangon_vuahoi/core/widgets/tag.dart';

void main() {
  testWidgets('Tag is a solid white-text label that keeps its case; Eyebrow has no box', (tester) async {
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(360, 800),
      builder: (_, _) => const MaterialApp(
        home: Column(children: [
          Tag('Tiết kiệm 33.000đ'),
          Tag('Đã giữ', tone: TagTone.success),
          Eyebrow('HÔM NAY', dot: true),
        ]),
      ),
    ));
    expect(find.text('Tiết kiệm 33.000đ'), findsOneWidget);
    final box = tester.widget<DecoratedBox>(find.ancestor(of: find.text('Đã giữ'), matching: find.byType(DecoratedBox)).first);
    expect((box.decoration as BoxDecoration).color, AppColors.success);
    expect(tester.widget<Text>(find.text('Đã giữ')).style?.color, Colors.white);
    expect(tester.widget<Text>(find.text('HÔM NAY')).style?.color, AppColors.primaryStrong);
  });
}
