import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';

import 'helpers/catalog_fixtures.dart';
import 'helpers/test_di.dart';

/// Android can hand the app a 0x0 window for its first frame and while in the background. Sizes scaled with
/// ScreenUtil must come out of that right, also in private widgets ScreenUtil does not rebuild by itself.
void main() {
  testWidgets('spacing is right after a 0x0 first frame and after coming back from the background', (tester) async {
    tester.view.physicalSize = Size.zero;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await useFakeApi(fakeCatalogApi([]));
    await tester.pumpWidget(const VnvhApp());
    await tester.pump(const Duration(milliseconds: 50));
    tester.view.physicalSize = const Size(1080, 2424); // 540 wide: 16 on the 360 design is 24
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(TextField)).left, 24);

    tester.view.physicalSize = Size.zero;
    await tester.pump();
    tester.view.physicalSize = const Size(1080, 2424);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(TextField)).left, 24);
  });
}
