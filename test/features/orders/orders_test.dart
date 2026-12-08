import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:vuangon_vuahoi/app.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/orders_fixtures.dart';
import '../../helpers/pickup_fixtures.dart';
import '../../helpers/store_fixtures.dart';
import '../../helpers/test_di.dart';

Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

final _mixed = ordersJson([
  orderJson(),
  orderJson(id: 'res-2', code: 'ABCD2345', buyer: 'Phạm Minh', quantity: 1),
  orderJson(
    id: 'res-3',
    status: 'picked_up',
    quantity: 3,
    pickedUpQuantity: 2,
    buyer: 'Lê Hoa',
  ),
  orderJson(id: 'res-4', status: 'no_show', buyer: 'Vũ Nam'),
  orderJson(id: 'res-5', status: 'cancelled', buyer: 'Đỗ Bình'),
]);

void phone(
  WidgetTester tester, {
  Size size = const Size(1080, 2400),
  double dpr = 3.0,
  double textScale = 1.0,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = dpr;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Signed in as store staff on the store tab; `GET .../reservations` answers [orders].
Future<FakeHttpAdapter> openStoreTab(
  WidgetTester tester,
  Object? Function() orders, {
  Future<void>? hold,
  String role = 'staff',
  Object? Function(RequestOptions options)? onOther,
}) async {
  final adapter = await useFakeApi(
    fakeMeApi(
      profile: const {'fullName': 'Nguyễn Văn An', 'phone': '+84912345678'},
      stores: [membershipJson(role: role)],
      fallback: fakeStoreApi(
        byId: {'store-1': storeJson(role: role)},
        fallback: fakeOrdersApi(
          orders,
          fallback: (o) =>
              onOther?.call(o) ??
              fakePickupApi()(o) ??
              fakeCatalogApi([])(o),
        ),
      ),
    ),
  );
  if (hold != null) {
    adapter.gate = (o) => o.path.endsWith('/reservations') ? hold : null;
  }
  fakeAuth.token = 'saved-session';
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
  await tester.tap(navItem('Quán của tôi'));
  // With [hold] the list is still loading: the shimmer never settles.
  hold == null
      ? await tester.pumpAndSettle()
      : await tester.pump(const Duration(milliseconds: 300));
  return adapter;
}

int loads(FakeHttpAdapter a) => a.requests
    .where((r) => r.method == 'GET' && r.path.endsWith('/reservations'))
    .length;

void main() {
  testWidgets(
    'shows today\'s summary and the waiting tickets, with the last 4 characters of the code',
    (tester) async {
      phone(tester);
      final adapter = await openStoreTab(tester, () => _mixed);

      expect(
        find.textContaining('2 vé · 3 túi · 90.000đ', findRichText: true),
        findsOneWidget,
      ); // to collect
      expect(
        find.textContaining('1 vé · 2 túi · 60.000đ', findRichText: true),
        findsOneWidget,
      ); // picked up
      expect(
        find.textContaining('1 vé · 1 túi', findRichText: true),
        findsOneWidget,
      ); // no-show
      expect(find.text('Trần Thị Lan'), findsOneWidget);
      expect(find.text('Túi bánh mì cuối ngày × 2'), findsWidgets);
      expect(find.textContaining('Mã 9QXP'), findsOneWidget);
      expect(find.textContaining('Mã 2345'), findsOneWidget);
      expect(find.textContaining('7K3M'), findsNothing); // only the tail
      expect(find.text('Lê Hoa'), findsNothing); // other filters
      expect(
        adapter.requests
            .where((r) => r.path.endsWith('/reservations'))
            .every((r) => r.queryParameters.isEmpty),
        isTrue,
      ); // today
    },
  );

  testWidgets(
    'filters: Đã nhận shows handed-over bags, Khác shows no-show and cancelled',
    (tester) async {
      phone(tester);
      await openStoreTab(tester, () => _mixed);

      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Đã nhận')); // the filters sit below the store's buttons
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Đã nhận'));
      await tester.pumpAndSettle();
      expect(find.text('Lê Hoa'), findsOneWidget);
      expect(
        find.text('Túi bánh mì cuối ngày × 2'),
        findsOneWidget,
      ); // 2 of 3 handed over
      expect(find.text('60.000đ'), findsOneWidget);
      expect(find.text('Trần Thị Lan'), findsNothing);

      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Khác')); // the filters sit below the store's buttons
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Khác'));
      await tester.pumpAndSettle();
      expect(find.text('Vũ Nam'), findsOneWidget);
      expect(find.text('Đỗ Bình'), findsOneWidget);
      expect(find.text('Không đến'), findsWidgets);
      expect(find.text('Đã hủy'), findsOneWidget);
      expect(find.text('Lê Hoa'), findsNothing);
    },
  );

  testWidgets(
    'tap a waiting ticket: result sheet from verify, confirm, then the list and summary reload',
    (tester) async {
      phone(tester);
      var confirmed = false;
      final adapter = await openStoreTab(
        tester,
        () => confirmed
            ? ordersJson(
                [
                  orderJson(
                    id: 'res-1',
                    status: 'picked_up',
                    pickedUpQuantity: 2,
                  ),
                ],
                summary: {
                  'toCollect': {'tickets': 0, 'bags': 0, 'amountVnd': 0},
                  'pickedUp': {'tickets': 1, 'bags': 2, 'amountVnd': 60000},
                  'noShow': {'tickets': 0, 'bags': 0},
                  'cancelled': {'tickets': 0},
                },
              )
            : ordersJson([orderJson()]),
      );
      final first = loads(adapter); // the account reload also asks once more

      await tester.ensureVisible(find.text('Trần Thị Lan')); // below the store's buttons
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trần Thị Lan'));
      await tester.pumpAndSettle();
      expect(adapter.requests.last.path, '/store/store-1/pickups/verify');
      expect((adapter.requests.last.data as Map)['code'], '7K3M9QXP');
      expect(find.text('Hợp lệ'), findsOneWidget);

      confirmed = true;
      await tester.tap(find.text('Xác nhận đã giao'));
      await tester.pumpAndSettle();
      expect(find.text('Đã xác nhận giao'), findsOneWidget);
      await tester.tap(find.text('Quét vé tiếp'));
      await tester.pumpAndSettle();

      expect(loads(adapter), first + 1);
      expect(find.text('Hôm nay chưa có đơn nào.'), findsNothing);
      expect(find.text('Chưa có đơn nào chờ nhận.'), findsOneWidget);
      expect(
        find.textContaining('0 vé · 0 túi · 0đ', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('1 vé · 2 túi · 60.000đ', findRichText: true),
        findsOneWidget,
      );
    },
  );

  testWidgets('a ticket the store no longer finds says so and keeps the list', (
    tester,
  ) async {
    phone(tester);
    await useFakeApi(
      fakeMeApi(
        profile: const {'fullName': 'An', 'phone': '+84912345678'},
        stores: [membershipJson()],
        fallback: fakeStoreApi(
          byId: {'store-1': storeJson()},
          fallback: fakeOrdersApi(
            () => ordersJson([orderJson()]),
            fallback: (o) => o.path.endsWith('/verify')
                ? const FakeReply(404, {
                    'code': 'RESERVATION_NOT_FOUND',
                    'message': 'x',
                  })
                : fakeCatalogApi([])(o),
          ),
        ),
      ),
    );
    fakeAuth.token = 'saved-session';
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    await tester.tap(navItem('Quán của tôi'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Trần Thị Lan')); // below the store's buttons
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trần Thị Lan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Không tìm thấy vé này'), findsOneWidget);
    expect(find.text('Trần Thị Lan'), findsOneWidget);
  });

  testWidgets('an empty day and an empty filter have their own messages', (
    tester,
  ) async {
    phone(tester);
    await openStoreTab(
      tester,
      () => ordersJson(
        [],
        summary: {
          'toCollect': {'tickets': 0, 'bags': 0, 'amountVnd': 0},
          'pickedUp': {'tickets': 0, 'bags': 0, 'amountVnd': 0},
          'noShow': {'tickets': 0, 'bags': 0},
          'cancelled': {'tickets': 0},
        },
      ),
    );
    expect(find.text('Hôm nay chưa có đơn nào.'), findsOneWidget);
  });

  testWidgets('an empty filter says what is missing', (tester) async {
    phone(tester);
    await openStoreTab(tester, () => ordersJson([orderJson()]));
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Khác')); // the filters sit below the store's buttons
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Khác'));
    await tester.pumpAndSettle();
    expect(find.text('Không có đơn không đến hay đã hủy.'), findsOneWidget);
  });

  testWidgets('shows a skeleton on the first load, then the list', (
    tester,
  ) async {
    phone(tester);
    final hold = Completer<void>();
    await openStoreTab(tester, () => _mixed, hold: hold.future);
    expect(find.byWidgetPredicate((w) => w is Skeletonizer), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Hôm nay chưa có đơn nào.'), findsNothing);

    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate((w) => w is Skeletonizer), findsNothing);
    expect(find.text('Trần Thị Lan'), findsOneWidget);
  });

  testWidgets('an error offers a retry that reloads', (tester) async {
    phone(tester);
    var fail = true;
    final adapter = await openStoreTab(
      tester,
      () => fail
          ? const FakeReply(500, {'code': 'INTERNAL', 'message': 'x'})
          : _mixed,
    );
    final first = loads(adapter);
    expect(find.text('Chưa tải được danh sách đơn'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(loads(adapter), first + 1);
    expect(find.text('Trần Thị Lan'), findsOneWidget);
  });

  testWidgets('pull to refresh reloads, and a failed refresh keeps the list', (
    tester,
  ) async {
    phone(tester);
    var fail = false;
    final adapter = await openStoreTab(
      tester,
      () => fail
          ? const FakeReply(500, {'code': 'INTERNAL', 'message': 'x'})
          : _mixed,
    );
    final first = loads(adapter);

    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(loads(adapter), first + 1);

    fail = true;
    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(loads(adapter), first + 2);
    expect(find.text('Trần Thị Lan'), findsOneWidget);
    expect(find.textContaining('Chưa cập nhật được'), findsOneWidget);
  });

  testWidgets('lost access (403) on the list says so', (tester) async {
    phone(tester);
    await openStoreTab(
      tester,
      () => const FakeReply(403, {'code': 'FORBIDDEN', 'message': 'x'}),
    );
    expect(find.text('Bạn không còn quyền với quán này'), findsOneWidget);
    expect(find.text('Tiệm Bánh Nắng'), findsOneWidget); // the card still shows
  });

  testWidgets('fits a small phone with large text', (tester) async {
    phone(tester, size: const Size(640, 1136), dpr: 2.0, textScale: 2.0);
    await openStoreTab(tester, () => _mixed);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Khác')); // the filters sit below the store's buttons
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Khác'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('store cancels an order', () {
    bool isCancel(RequestOptions o) =>
        o.method == 'POST' && o.path == '/store/store-1/reservations/res-1/cancel';

    Object? cancelled(RequestOptions o) => isCancel(o)
        ? {
            'id': 'res-1',
            'code': '7K3M9QXP',
            'status': 'cancelled',
            'cancelledAt': '2026-12-08T03:00:00.000Z',
            'cancelledBy': 'store',
            'cancelReason': 'closed',
          }
        : null;

    Future<void> openDialog(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Hủy đơn').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hủy đơn').first);
      await tester.pumpAndSettle();
    }

    testWidgets('staff never see Hủy đơn', (tester) async {
      phone(tester);
      await openStoreTab(tester, () => ordersJson([orderJson()]));
      expect(find.text('Trần Thị Lan'), findsOneWidget);
      expect(find.text('Hủy đơn'), findsNothing);
    });

    testWidgets('owner: only waiting orders have it; the dialog warns, sends reason and note, reloads and shows the reason', (tester) async {
      phone(tester);
      var done = false;
      final adapter = await openStoreTab(
        tester,
        () => ordersJson([
          done
              ? {...orderJson(status: 'cancelled'), 'cancelledBy': 'store', 'cancelReason': 'closed'}
              : orderJson(),
          orderJson(id: 'res-3', status: 'picked_up', pickedUpQuantity: 2, buyer: 'Lê Hoa'),
        ]),
        role: 'owner',
        onOther: (o) {
          if (isCancel(o)) done = true;
          return cancelled(o);
        },
      );
      expect(find.text('Hủy đơn'), findsOneWidget); // the waiting one only
      final first = loads(adapter);

      await openDialog(tester);
      expect(find.text('Hết túi'), findsOneWidget);
      expect(find.text('Quán đóng cửa'), findsOneWidget);
      expect(find.text('Lý do khác'), findsOneWidget);
      expect(find.text('Khách sẽ được hoàn tiền nếu đã thanh toán và nhận email thông báo.'), findsOneWidget);

      await tester.tap(find.text('Quán đóng cửa'));
      await tester.enterText(find.byType(TextField), '  Mất điện  ');
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Hủy đơn')));
      await tester.pumpAndSettle();

      final post = adapter.requests.singleWhere(isCancel);
      expect(post.data, {'reason': 'closed', 'note': 'Mất điện'});
      expect(loads(adapter), first + 1);
      expect(find.text('Đã hủy đơn'), findsOneWidget); // snackbar
      expect(find.byType(AlertDialog), findsNothing);

      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Khác'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Khác'));
      await tester.pumpAndSettle();
      expect(find.text('Quán đã hủy · Quán đóng cửa'), findsOneWidget);
    });

    testWidgets('no note: the body has only the reason', (tester) async {
      phone(tester);
      final adapter = await openStoreTab(tester, () => ordersJson([orderJson()]), role: 'owner', onOther: cancelled);
      await openDialog(tester);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Hủy đơn')));
      await tester.pumpAndSettle();
      expect(adapter.requests.singleWhere(isCancel).data, {'reason': 'sold_out'});
    });

    for (final (status, code, message) in [
      (403, 'FORBIDDEN', 'Chỉ chủ quán được hủy đơn'),
      (409, 'CANCEL_NOT_ALLOWED', 'Đơn này không còn hủy được'),
    ]) {
      testWidgets('$status shows "$message" and keeps the dialog', (tester) async {
        phone(tester);
        await openStoreTab(
          tester,
          () => ordersJson([orderJson()]),
          role: 'owner',
          onOther: (o) => isCancel(o) ? FakeReply(status, {'code': code, 'message': 'x'}) : null,
        );
        await openDialog(tester);
        await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Hủy đơn')));
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
        expect(find.byType(AlertDialog), findsOneWidget);
      });
    }

    testWidgets('the dialog fits a small phone with large text', (tester) async {
      phone(tester, size: const Size(640, 1136), dpr: 2.0, textScale: 2.0);
      await openStoreTab(tester, () => ordersJson([orderJson()]), role: 'owner', onOther: cancelled);
      await openDialog(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
