import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/catalog.dart';

import 'fixtures.dart';

void main() {
  final bread = Bag.fromJson(bagJson());
  final lastOne = Bag.fromJson(bagJson(id: 'bag-2', name: 'Đậu hũ hành lá', storeName: 'Bếp Chay Lá Sen Xanh', quantityLeft: 1));

  testWidgets("lists today's bags with stock, pickup time and prices", (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(VnvhApp(catalog: FakeCatalog([bread, lastOne])));
    await tester.pumpAndSettle();

    expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
    expect(find.text('Còn 6 túi'), findsOneWidget);
    expect(find.text('Chỉ còn 1 túi'), findsOneWidget);
    expect(find.text('Nhận 19:00–21:00'), findsNWidgets(2));
    expect(find.text('29.000đ'), findsNWidgets(2));
    expect(find.text('70.000đ'), findsNWidgets(2));
    expect(find.text('Hôm nay · 2 túi đang mở'), findsOneWidget);
  });

  testWidgets('offers a retry when the catalog cannot load', (tester) async {
    usePhoneScreen(tester);
    final catalog = FakeCatalog([bread], fail: true);
    await tester.pumpWidget(VnvhApp(catalog: catalog));
    await tester.pumpAndSettle();

    expect(find.text('Chưa tải được túi hôm nay'), findsOneWidget);
    catalog.fail = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
  });

  testWidgets('says so when no bag is open today', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(VnvhApp(catalog: FakeCatalog([])));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có túi nào mở bán'), findsOneWidget);
  });

  testWidgets('filters by category and sort from the bottom sheet', (tester) async {
    usePhoneScreen(tester);
    final catalog = FakeCatalog([bread]);
    await tester.pumpWidget(VnvhApp(catalog: catalog));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bộ lọc'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Bánh'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Giá thấp đến cao'));
    await tester.tap(find.text('Xem kết quả'));
    await tester.pumpAndSettle();

    expect(catalog.lastQuery?.category, 'bakery');
    expect(catalog.lastQuery?.sort, BagSort.priceAsc);
    // Active filters stay visible and removable under the search bar.
    expect(find.widgetWithText(InputChip, 'Bánh'), findsOneWidget);
    await tester.tap(find.descendant(of: find.widgetWithText(InputChip, 'Bánh'), matching: find.byIcon(Icons.close)));
    await tester.pumpAndSettle();
    expect(catalog.lastQuery?.category, isNull);
  });

  testWidgets('filter sheet fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136); // 320×568, iPhone SE 1st gen
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(VnvhApp(catalog: FakeCatalog([bread])));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bộ lọc'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull); // no RenderFlex overflow
    await tester.scrollUntilVisible(find.text('Xem kết quả'), 100, scrollable: find.byType(Scrollable).last);
    expect(find.text('Xem kết quả').hitTestable(), findsOneWidget);
  });

  testWidgets('searches after the user stops typing', (tester) async {
    usePhoneScreen(tester);
    final catalog = FakeCatalog([bread]);
    await tester.pumpWidget(VnvhApp(catalog: catalog));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'banh mi');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(catalog.lastQuery?.q, 'banh mi');
  });

  testWidgets('opens the bag detail with pickup, cutoff and address', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(VnvhApp(catalog: FakeCatalog([bread])));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Túi bánh mì cuối ngày'));
    await tester.pumpAndSettle();

    expect(find.text('Hôm nay, 19:00–21:00'), findsOneWidget);
    expect(find.text('Nhận đặt đến 18:45'), findsOneWidget);
    expect(find.text('42 Lê Thánh Tôn, Phường Sài Gòn, Quận 1'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing); // detail sits above the tabs
  });
}
