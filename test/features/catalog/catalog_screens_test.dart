import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/features/catalog/presentation/widgets/bag_card.dart' show bagPhotoHeroTag;
import 'package:vuangon_vuahoi/features/catalog/presentation/widgets/bag_image.dart';

import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/test_di.dart';

/// Render at a common phone width (360 logical px) instead of the 800×600 test default.
/// Tall (1600 dp), because the Discover header is long and would push the first card off a 800 dp screen.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  final bread = bagJson();
  final lastOne = bagJson(id: 'bag-2', name: 'Đậu hũ hành lá', storeName: 'Bếp Chay Lá Sen Xanh', quantityLeft: 1);

  group('Khám phá', () {
    testWidgets("lists today's bags with stock, pickup time and prices", (tester) async {
      tester.view.physicalSize = const Size(1080, 4800); // tall: the header pushes the second card past 800 dp
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await useFakeApi(fakeCatalogApi([bread, lastOne]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
      expect(find.text('Còn 6 túi'), findsOneWidget);
      expect(find.text('Chỉ còn 1 túi'), findsOneWidget);
      expect(find.text('Nhận 19:00–21:00'), findsNWidgets(2));
      expect(find.text('29.000đ'), findsNWidgets(2));
      expect(find.text('70.000đ'), findsNWidgets(2));
      expect(find.text('2 túi đang mở'), findsOneWidget);
    });

    testWidgets('the price sits at the right edge of the card', (tester) async {
      // The test font's square glyphs are much wider than Be Vietnam Pro, so give it a
      // 600 dp screen to fit pickup time and price on one line, as a real 360 dp phone does.
      tester.view.physicalSize = const Size(1800, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      final cardRight = tester.getTopRight(find.byType(Card)).dx;
      final priceRight = tester.getTopRight(find.text('29.000đ')).dx;
      expect(cardRight - priceRight, moreOrLessEquals(16.w, epsilon: 1)); // the card's inner padding, scaled to this 600 dp screen
    });

    testWidgets('offers a retry when the catalog cannot load', (tester) async {
      usePhoneScreen(tester);
      final api = await useFakeApi(fakeCatalogApi([bread]));
      api.offline = true;
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      expect(find.text('Chưa tải được túi hôm nay'), findsOneWidget);
      expect(find.text('Kiểm tra kết nối mạng rồi thử lại.'), findsOneWidget);
      api.offline = false;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
    });

    testWidgets('says so when no bag is open today', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(fakeCatalogApi([]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      expect(find.text('Chưa có túi nào mở bán'), findsOneWidget);
    });

    testWidgets('filters by category and sort from the bottom sheet', (tester) async {
      usePhoneScreen(tester);
      final api = await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Bộ lọc'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Bánh'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Giá thấp đến cao'));
      await tester.tap(find.text('Xem kết quả'));
      await tester.pumpAndSettle();

      expect(api.last.uri.queryParameters, {'category': 'bakery', 'sort': 'price_asc'});
      // Active filters stay visible and removable under the search bar.
      expect(find.widgetWithText(InputChip, 'Bánh'), findsOneWidget);
      await tester.tap(find.descendant(of: find.widgetWithText(InputChip, 'Bánh'), matching: find.byIcon(Icons.close)));
      await tester.pumpAndSettle();
      expect(api.last.uri.queryParameters, {'sort': 'price_asc'});
    });

    testWidgets('category tiles filter the list and the sheet shows the same pick', (tester) async {
      usePhoneScreen(tester);
      final api = await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      Finder tile(String label) => find.bySemanticsLabel(RegExp('^$label\$')).last; // the active-filter chip says the same
      expect(tester.getSemantics(tile('Tất cả')).flagsCollection.isSelected, Tristate.isTrue);
      await tester.tap(tile('Bánh'));
      await tester.pumpAndSettle();

      expect(api.last.uri.queryParameters, {'category': 'bakery'});
      expect(tester.getSemantics(tile('Bánh')).flagsCollection.isSelected, Tristate.isTrue);
      expect(tester.getSize(tile('Bánh')).height, greaterThanOrEqualTo(48));
      await tester.tap(find.byTooltip('Bộ lọc'));
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Bánh')).selected, isTrue);
    });

    testWidgets('a bag shows what it saves on the photo, and the header fits a small phone', (tester) async {
      tester.view.physicalSize = const Size(640, 1136); // 320×568
      tester.view.devicePixelRatio = 2.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();
      // Past the header, however tall it is at this text size.
      await tester.scrollUntilVisible(find.text('Tiết kiệm 41.000đ'), 200, scrollable: mainList);
      await tester.pumpAndSettle();

      expect(find.text('Tiết kiệm 41.000đ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the list fits a large phone', (tester) async {
      tester.view.physicalSize = const Size(1290, 2796); // 430×932, iPhone Pro Max
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await useFakeApi(fakeCatalogApi([bread, lastOne]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
      expect(tester.takeException(), isNull); // no RenderFlex overflow
    });

    testWidgets('filter sheet fits a small phone with large text', (tester) async {
      tester.view.physicalSize = const Size(640, 1136); // 320×568, iPhone SE 1st gen
      tester.view.devicePixelRatio = 2.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Bộ lọc'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull); // no RenderFlex overflow
      await tester.scrollUntilVisible(find.text('Xem kết quả'), 100, scrollable: find.byType(Scrollable).last);
      expect(find.text('Xem kết quả').hitTestable(), findsOneWidget);
    });

    testWidgets('searches after the user stops typing', (tester) async {
      usePhoneScreen(tester);
      final api = await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'banh mi');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(api.last.uri.queryParameters['q'], 'banh mi');
    });

    testWidgets('the clear button empties the search and reloads', (tester) async {
      usePhoneScreen(tester);
      final api = await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();
      expect(find.byTooltip('Xóa'), findsNothing);

      await tester.enterText(find.byType(TextField), 'banh mi');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Xóa'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Xóa'), findsNothing);
      expect(api.last.uri.queryParameters['q'], anyOf(isNull, isEmpty));
    });

    testWidgets('a failed reload keeps the list and says why', (tester) async {
      usePhoneScreen(tester);
      final api = await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      api.offline = true;
      await tester.enterText(find.byType(TextField), 'banh');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
      expect(find.text('Chưa tải được túi. Kiểm tra kết nối mạng rồi thử lại.'), findsOneWidget);
    });
  });

  group('Chi tiết túi', () {
    testWidgets('the card photo flies into the detail (same hero), small copy shown while the large loads', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();
      final tag = bagPhotoHeroTag(bread['id'] as String);
      expect(find.byWidgetPredicate((w) => w is Hero && w.tag == tag), findsOneWidget);

      await tester.tap(find.text('Túi bánh mì cuối ngày'));
      await tester.pumpAndSettle();
      final photo = find.descendant(of: find.byWidgetPredicate((w) => w is Hero && w.tag == tag), matching: find.byType(BagImage));
      expect(tester.widget<BagImage>(photo).preview, (bread['image'] as Map)['md']); // the cached list copy
    });

    testWidgets('opens the bag detail with pickup, cutoff and address', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Túi bánh mì cuối ngày'));
      await tester.pumpAndSettle();

      expect(find.text('19:00 – 21:00'), findsOneWidget);
      expect(find.text('Nhận đặt đến 18:45'), findsOneWidget);
      expect(find.text('42 Lê Thánh Tôn, Phường Sài Gòn, Quận 1'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing); // detail sits above the tabs
    });

    testWidgets('fits a small phone with large text', (tester) async {
      tester.view.physicalSize = const Size(640, 1136); // 320×568
      tester.view.devicePixelRatio = 2.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      // Large text pushes the card below the fold; scroll to the stock badge at its top and open it.
      await tester.scrollUntilVisible(find.text('Còn 6 túi'), 200, scrollable: mainList);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Còn 6 túi'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull); // no RenderFlex overflow
      expect(find.text('Đặt giữ 0đ'), findsOneWidget); // total and button stack at large text
    });

    testWidgets('a bag removed since the list loaded says so and leads back', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi((options) => options.uri.pathSegments.length == 2
          ? {'date': '2026-12-07', 'items': [bread]}
          : const FakeReply(404, {'code': 'NOT_FOUND', 'message': 'bag not found'}));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Túi bánh mì cuối ngày'));
      await tester.pumpAndSettle();

      expect(find.text('Túi này không còn mở bán'), findsOneWidget);
      await tester.tap(find.text('Xem túi khác'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('keeps showing the bag when the refresh fails', (tester) async {
      usePhoneScreen(tester);
      final api = await useFakeApi(fakeCatalogApi([bread]));
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();

      api.offline = true;
      await tester.tap(find.text('Túi bánh mì cuối ngày'));
      await tester.pumpAndSettle();

      expect(find.text('19:00 – 21:00'), findsOneWidget);
      expect(find.text('Chưa cập nhật được túi này. Kiểm tra kết nối mạng rồi thử lại.'), findsOneWidget);
    });
  });
}
