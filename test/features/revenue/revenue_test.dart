import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/features/revenue/presentation/bloc/revenue_bloc.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/store_fixtures.dart';
import '../../helpers/test_di.dart';

const _profile = {'fullName': 'Chủ quán', 'phone': '+84987654321'};

Map<String, Object?> revenueJson({int payable = 0, int paidOut = 0, int available = 0}) => {
      'from': '2026-12-01',
      'to': '2026-12-07',
      'sales': {'tickets': 12, 'bags': 20, 'grossVnd': 1250000},
      'commissionBps': 1000,
      'online': {'sellerPayableVnd': payable, 'paidOutVnd': paidOut, 'balanceVnd': payable - paidOut, 'availableVnd': available},
    };

Object? Function(RequestOptions) api({String role = 'owner', Object? revenue}) => fakeMeApi(
      profile: _profile,
      stores: [membershipJson(role: role)],
      fallback: (o) {
        if (o.path == '/store/store-1/revenue') return revenue ?? revenueJson();
        if (o.path == '/store/store-1/reservations') return {'date': '2026-12-07', 'summary': null, 'items': []};
        return fakeStoreApi(byId: {'store-1': storeJson(role: role)}, fallback: fakeCatalogApi([]))(o);
      },
    );

Future<void> openRevenue(WidgetTester tester) async {
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Quán của tôi')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Doanh thu'));
  await tester.tap(find.text('Doanh thu'));
  await tester.pumpAndSettle();
}

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  test('a month runs from its first day to its last, or to today while it is the current one', () {
    final now = DateTime.parse('2026-12-07T10:00:00Z');
    expect(monthRange((year: 2026, month: 12), now), ('2026-12-01', '2026-12-07'));
    expect(monthRange((year: 2026, month: 11), now), ('2026-11-01', '2026-11-30'));
    expect(monthRange((year: 2024, month: 2), now), ('2024-02-01', '2024-02-29'));
    expect(vnMonthOf(DateTime.parse('2026-11-30T17:30:00Z')), (year: 2026, month: 12)); // 00:30 on 1/12 in Vietnam
  });

  testWidgets('an owner sees sales, the estimated commission and, when there is any, the online balance', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api(revenue: revenueJson(payable: 53100, paidOut: 20000, available: 33100)));
    fakeAuth.token = 'saved-session';
    await openRevenue(tester);

    expect(find.text('12 vé · 20 túi'), findsOneWidget);
    expect(find.text('1.250.000đ'), findsOneWidget);
    expect(find.text('Phí nền tảng (10%), ước tính'), findsOneWidget);
    expect(find.text('125.000đ'), findsOneWidget);
    expect(find.text('Thanh toán online'), findsOneWidget);
    expect(find.text('33.100đ'), findsOneWidget);
  });

  testWidgets('no online sales: no online section', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api());
    fakeAuth.token = 'saved-session';
    await openRevenue(tester);

    expect(find.text('Thanh toán online'), findsNothing);
  });

  testWidgets('moving to the previous month asks for that month; the next month is closed while on the current one', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api());
    fakeAuth.token = 'saved-session';
    await openRevenue(tester);

    final next = tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_right));
    expect(next.onPressed, isNull);
    await tester.tap(find.byTooltip('Tháng trước'));
    await tester.pumpAndSettle();

    final asked = adapter.requests.where((r) => r.path == '/store/store-1/revenue').map((r) => r.queryParameters['from']).toList();
    expect(asked, hasLength(2));
    expect(asked.last, isNot(asked.first));
  });

  testWidgets('staff do not get the revenue button', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api(role: 'staff'));
    fakeAuth.token = 'saved-session';
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Quán của tôi')));
    await tester.pumpAndSettle();

    expect(find.text('Doanh thu'), findsNothing);
  });

  testWidgets('lost owner rights: says so', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api(revenue: const FakeReply(403, {'code': 'FORBIDDEN', 'message': 'owners only'})));
    fakeAuth.token = 'saved-session';
    await openRevenue(tester);

    expect(find.text('Chỉ chủ quán xem được doanh thu'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await useFakeApi(api(revenue: revenueJson(payable: 53100, paidOut: 20000, available: 33100)));
    fakeAuth.token = 'saved-session';
    await openRevenue(tester);

    expect(tester.takeException(), isNull);
  });
}
