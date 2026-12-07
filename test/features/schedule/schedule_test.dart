import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/features/schedule/presentation/bloc/schedule_bloc.dart';
import 'package:vuangon_vuahoi/features/schedule/presentation/schedule_labels.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/store_fixtures.dart';
import '../../helpers/test_di.dart';

const _profile = {'fullName': 'Chủ quán', 'phone': '+84987654321'};
const _base = '/store/store-1/listings';
final _today = vnDateOf(DateTime.now());
final _tomorrow = vnDateOf(DateTime.now(), 1);

Map<String, Object?> listingJson({
  String id = 'l-1',
  String templateId = 't-1',
  String name = 'Túi bánh mì cuối ngày',
  String? date,
  int total = 6,
  int booked = 0,
  String status = 'open',
  bool bookable = true,
  String start = '18:00',
  String end = '20:00',
}) {
  final d = date ?? _today;
  return {
    'id': id,
    'templateId': templateId,
    'name': name,
    'salePrice': 29000,
    'date': d,
    'quantityTotal': total,
    'quantityLeft': total - booked,
    'booked': booked,
    'pickupStart': DateTime.parse('${d}T$start:00+07:00').toUtc().toIso8601String(),
    'pickupEnd': DateTime.parse('${d}T$end:00+07:00').toUtc().toIso8601String(),
    'status': status,
    'bookable': bookable && status == 'open',
  };
}

Map<String, Object?> templateJson(String id, String name, {bool archived = false}) => {
  'id': id,
  'name': name,
  'description': null,
  'allergens': null,
  'originalPrice': 70000,
  'salePrice': 29000,
  'archived': archived,
  'hasPhoto': false,
  'image': {'sm': 'https://media.test/sm.webp', 'md': 'https://media.test/md.webp', 'lg': 'https://media.test/lg.webp'},
};

/// A store whose listings (by day) change as the owner works; [reply] overrides "METHOD path".
Object? Function(RequestOptions) api({
  String role = 'owner',
  List<Map<String, Object?>> listings = const [],
  List<Map<String, Object?>>? templates,
  List<int> copies = const [],
  Map<String, Object?> reply = const {},
}) {
  final all = [...listings];
  final copyResults = [...copies]; // what each copy reports, in order
  final bags =
      templates ??
      [
        templateJson('t-1', 'Túi bánh mì cuối ngày'),
        templateJson('t-2', 'Túi bánh ngọt'),
        templateJson('t-3', 'Túi cũ', archived: true),
      ];
  Map<String, Object?> day(String date) => {
    'date': date,
    'items': [
      for (final l in all)
        if (l['date'] == date) l,
    ],
  };
  return fakeMeApi(
    profile: _profile,
    stores: [membershipJson(role: role)],
    fallback: (o) {
      final key = '${o.method} ${o.path}';
      if (reply.containsKey(key)) return reply[key];
      if (o.path == '/store/store-1/reservations') return {'date': _today, 'summary': null, 'items': []};
      if (key == 'GET /store/store-1/templates') return {'items': bags};
      if (key == 'GET $_base') return day(o.queryParameters['date'] as String);
      if (key == 'POST $_base') {
        final b = o.data as Map;
        final name = bags.firstWhere((t) => t['id'] == b['templateId'])['name'] as String;
        final l = listingJson(
          id: 'l-${all.length + 1}',
          templateId: b['templateId'] as String,
          name: name,
          date: b['date'] as String,
          total: b['quantity'] as int,
          start: b['pickupStart'] as String,
          end: b['pickupEnd'] as String,
        );
        all.add(l);
        return l;
      }
      if (key == 'POST $_base/copy') {
        final to = (o.data as Map)['to'] as String;
        final copied = copyResults.removeAt(0);
        for (var i = 0; i < copied; i++) {
          all.add(listingJson(id: 'c-$i', templateId: 't-${i + 1}', name: bags[i]['name'] as String, date: to));
        }
        return {'copied': copied, ...day(to)};
      }
      final m = RegExp('^$_base/([^/]+)(?:/(pause|resume))?\$').firstMatch(o.path);
      if (m != null) {
        final l = all.firstWhere((l) => l['id'] == m.group(1));
        switch (m.group(2)) {
          case 'pause':
            l
              ..['status'] = 'paused'
              ..['bookable'] = false;
          case 'resume':
            l
              ..['status'] = 'open'
              ..['bookable'] = true;
          default:
            final q = (o.data as Map)['quantity'] as int;
            l
              ..['quantityLeft'] = q - (l['booked'] as int)
              ..['quantityTotal'] = q;
        }
        return l;
      }
      return fakeStoreApi(
        byId: {'store-1': storeJson(role: role)},
        fallback: fakeCatalogApi([]),
      )(o);
    },
  );
}

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Future<void> openSchedule(WidgetTester tester) async {
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Quán của tôi')));
  await tester.pumpAndSettle();
  await tapText(tester, 'Lịch bán');
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  test('day titles', () {
    expect(dayTitle(0, '2026-12-07'), 'Hôm nay · 07/12');
    expect(dayTitle(1, '2026-12-08'), 'Ngày mai · 08/12');
    expect(dayTitle(2, '2026-12-09'), 'Thứ 4 · 09/12');
    expect(dayTitle(6, '2026-12-13'), 'Chủ nhật · 13/12');
    expect(vnDateOf(DateTime.parse('2026-12-07T17:30:00Z')), '2026-12-08'); // 00:30 in Vietnam
  });

  testWidgets('staff see the day but cannot change it', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(
      api(
        role: 'staff',
        listings: [
          listingJson(booked: 2),
          listingJson(id: 'l-2', name: 'Túi bánh ngọt', status: 'paused'),
        ],
      ),
    );
    fakeAuth.token = 'saved-session';
    await openSchedule(tester);

    expect(find.textContaining('Hôm nay'), findsOneWidget);
    expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
    expect(find.text('Đã đặt 2/6 · còn 4'), findsOneWidget);
    expect(find.text('Đang bán'), findsOneWidget);
    expect(find.text('Tạm dừng'), findsOneWidget); // the chip, not a button
    expect(find.text('Thêm túi'), findsNothing);
    expect(find.text('Sửa'), findsNothing);
  });

  testWidgets('an owner adds a bag to tomorrow', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api());
    fakeAuth.token = 'saved-session';
    await openSchedule(tester);
    expect(find.text('Chưa có túi nào trong ngày này'), findsOneWidget);

    await tester.tap(find.byTooltip('Ngày sau'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ngày mai'), findsOneWidget);
    await tapText(tester, 'Thêm túi');
    await tapText(tester, 'Thêm vào lịch');
    expect(find.text('Chọn túi.'), findsOneWidget);

    await tester.tap(find.text('Túi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Túi cũ'), findsNothing); // archived bags are not offered
    await tapText(tester, 'Túi bánh ngọt · 29.000đ');
    await tester.enterText(find.widgetWithText(TextFormField, 'Số túi'), '8');
    await tapText(tester, 'Thêm vào lịch');

    final post = adapter.requests.singleWhere((r) => r.method == 'POST' && r.path == _base);
    expect(post.data, {
      'templateId': 't-2',
      'date': _tomorrow,
      'quantity': 8,
      'pickupStart': '18:00',
      'pickupEnd': '20:00',
    });
    expect(find.text('Túi bánh ngọt'), findsOneWidget);
    expect(find.text('Đã đặt 0/8 · còn 8'), findsOneWidget);
    expect(find.text('Đã lưu lịch bán.'), findsOneWidget);
  });

  testWidgets('a booked bag: quantity not below the bookings, pickup time locked, only the quantity is sent', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api(listings: [listingJson(booked: 3)]));
    fakeAuth.token = 'saved-session';
    await openSchedule(tester);

    await tapText(tester, 'Sửa');
    expect(find.text('Đã có khách đặt nên không đổi giờ được.'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Từ 18:00')).onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextFormField, 'Số túi'), '2');
    await tapText(tester, 'Lưu');
    expect(find.text('Không ít hơn 3 túi khách đã đặt.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Số túi'), '10');
    await tapText(tester, 'Lưu');
    final patch = adapter.requests.singleWhere((r) => r.method == 'PATCH');
    expect(
      [patch.path, patch.data],
      [
        '$_base/l-1',
        {'quantity': 10},
      ],
    );
    expect(find.text('Đã đặt 3/10 · còn 7'), findsOneWidget);
  });

  testWidgets('pause and resume a bag', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api(listings: [listingJson()]));
    fakeAuth.token = 'saved-session';
    await openSchedule(tester);

    await tapText(tester, 'Tạm dừng');
    expect(adapter.last.path, '$_base/l-1/pause');
    expect(find.text('Mở bán lại'), findsOneWidget);
    await tapText(tester, 'Mở bán lại');
    expect(adapter.last.path, '$_base/l-1/resume');
    expect(find.text('Đang bán'), findsOneWidget);
  });

  testWidgets('copy from yesterday fills the day and says how many; nothing to copy says why', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api(copies: [2, 0]));
    fakeAuth.token = 'saved-session';
    await openSchedule(tester);

    await tapText(tester, 'Chép từ hôm qua');
    expect((adapter.requests.singleWhere((r) => r.path == '$_base/copy').data as Map)['to'], _today);
    expect(find.text('Đã chép 2 túi từ hôm trước.'), findsOneWidget);
    expect(find.text('Túi bánh ngọt'), findsOneWidget);

    await tester.tap(find.byTooltip('Ngày sau'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Chép từ hôm trước');
    expect(find.text(copiedMessage(0)), findsOneWidget);
  });

  testWidgets('bags already on the day are not offered; when all are, says so', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(
      api(
        listings: [
          listingJson(),
          listingJson(id: 'l-2', templateId: 't-2', name: 'Túi bánh ngọt'),
        ],
      ),
    );
    fakeAuth.token = 'saved-session';
    await openSchedule(tester);
    await tapText(tester, 'Thêm túi');

    expect(find.text('Mọi túi đã có trong ngày này. Sửa số lượng ở từng túi.'), findsOneWidget);
  });

  testWidgets('a bag added meanwhile from another phone is explained', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(
      api(
        reply: {
          'POST $_base': const FakeReply(409, {'code': 'LISTING_EXISTS', 'message': 'x'}),
        },
      ),
    );
    fakeAuth.token = 'saved-session';
    await openSchedule(tester);
    await tester.tap(find.byTooltip('Ngày sau'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Thêm túi');
    await tester.tap(find.text('Túi'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Túi bánh ngọt · 29.000đ');
    await tapText(tester, 'Thêm vào lịch');

    expect(find.text('Túi này đã có trong ngày. Sửa số lượng thay vì thêm mới.'), findsOneWidget);
  });

  testWidgets('no bags to sell yet: points to "Túi mẫu"', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(api(templates: []));
    fakeAuth.token = 'saved-session';
    await openSchedule(tester);
    await tapText(tester, 'Thêm túi');

    expect(find.text('Chưa có túi mẫu nào đang bán. Thêm trong "Túi mẫu" trước.'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await useFakeApi(
      api(
        listings: [
          listingJson(booked: 2),
          listingJson(id: 'l-2', name: 'Túi bánh ngọt nhân kem sữa dừa', status: 'paused'),
        ],
      ),
    );
    fakeAuth.token = 'saved-session';
    await openSchedule(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Sửa').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sửa').first); // scrolling builds the next card, so not `.last`
    await tester.pumpAndSettle();
    expect(find.text('Sửa Túi bánh mì cuối ngày'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
