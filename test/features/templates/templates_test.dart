import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/core/media/photo_picker.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/store_fixtures.dart';
import '../../helpers/test_di.dart';

const _profile = {'fullName': 'Chủ quán', 'phone': '+84987654321'};
const _base = '/store/store-1/templates';

Map<String, Object?> templateJson({
  String id = 't-1',
  String name = 'Túi bánh mì cuối ngày',
  int originalPrice = 70000,
  int salePrice = 29000,
  bool archived = false,
  bool hasPhoto = false,
}) => {
  'id': id,
  'name': name,
  'description': null,
  'allergens': null,
  'originalPrice': originalPrice,
  'salePrice': salePrice,
  'archived': archived,
  'hasPhoto': hasPhoto,
  'image': {
    'sm': 'https://media.test/x/sm.webp',
    'md': 'https://media.test/x/md.webp',
    'lg': 'https://media.test/x/lg.webp',
  },
};

/// A store with [templates] that the API keeps as it is changed; [reply] overrides an answer by "METHOD path".
Object? Function(RequestOptions) api({
  String role = 'owner',
  List<Map<String, Object?>>? templates,
  Map<String, Object?> reply = const {},
}) {
  final items = [...?templates];
  Map<String, Object?> find(String id) => items.firstWhere((t) => t['id'] == id);
  return fakeMeApi(
    profile: _profile,
    stores: [membershipJson(role: role)],
    fallback: (o) {
      final key = '${o.method} ${o.path}';
      if (reply.containsKey(key)) return reply[key];
      if (o.path == '/store/store-1/reservations') return {'date': '2026-12-07', 'summary': null, 'items': []};
      if (key == 'GET $_base') return {'items': items};
      if (key == 'POST $_base') {
        final body = o.data as Map;
        final t = templateJson(
          id: 't-${items.length + 1}',
          name: body['name'] as String,
          originalPrice: body['originalPrice'] as int,
          salePrice: body['salePrice'] as int,
        );
        items.add(t);
        return t;
      }
      final m = RegExp('^$_base/([^/]+)(?:/(photo|archive|unarchive))?\$').firstMatch(o.path);
      if (m != null) {
        final t = find(m.group(1)!);
        switch (m.group(2)) {
          case null:
            t.addAll(Map<String, Object?>.from(o.data as Map));
          case 'photo':
            t['hasPhoto'] = true;
          case 'archive':
            t['archived'] = true;
          case 'unarchive':
            t['archived'] = false;
        }
        return t;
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

Future<void> openTemplates(WidgetTester tester) async {
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Quán của tôi')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Túi mẫu'));
  await tester.pump(); // let the scroll land before tapping
  await tester.tap(find.text('Túi mẫu'));
  await tester.pumpAndSettle();
}

Future<void> fillForm(
  WidgetTester tester, {
  String name = 'Túi bánh ngọt',
  String original = '90000',
  String sale = '35000',
}) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Tên túi'), name);
  await tester.enterText(find.widgetWithText(TextFormField, 'Giá gốc (đ)'), original);
  await tester.enterText(find.widgetWithText(TextFormField, 'Giá bán (đ)'), sale);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle(); // a focused field may still be scrolling itself into view
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('staff see the templates but cannot add or edit them', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(
      api(
        role: 'staff',
        templates: [
          templateJson(),
          templateJson(id: 't-2', name: 'Túi cũ', salePrice: 15000, archived: true),
        ],
      ),
    );
    fakeAuth.token = 'saved-session';
    await openTemplates(tester);

    expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
    expect(find.textContaining('29.000đ'), findsOneWidget);
    expect(find.text('Ngừng bán'), findsOneWidget);
    expect(find.text('Thêm túi mẫu'), findsNothing);
    await tester.tap(find.text('Túi bánh mì cuối ngày'));
    await tester.pumpAndSettle();
    expect(find.text('Sửa túi mẫu'), findsNothing);
  });

  testWidgets('an owner adds a template, then a photo, and the list shows it', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api());
    fakeAuth.token = 'saved-session';
    await openTemplates(tester);
    expect(find.text('Chưa có túi mẫu nào'), findsOneWidget);

    await tapText(tester, 'Thêm túi mẫu');
    expect(find.text('Lưu túi trước, rồi thêm ảnh.'), findsOneWidget);
    await fillForm(tester);
    await tapText(tester, 'Lưu túi mẫu');

    final created = adapter.requests.singleWhere((r) => r.method == 'POST' && r.path == _base);
    expect(created.data, {
      'name': 'Túi bánh ngọt',
      'description': null,
      'allergens': null,
      'originalPrice': 90000,
      'salePrice': 35000,
    });
    expect(find.text('Sửa túi mẫu'), findsOneWidget);

    await tapText(tester, 'Thêm ảnh');
    await tapText(tester, 'Chọn từ thư viện');
    expect(fakePhotoPicker.sources, [PhotoSource.gallery]);
    final upload = adapter.requests.singleWhere((r) => r.method == 'PUT');
    expect(upload.path, '$_base/t-1/photo');
    expect((upload.data as FormData).files.single.key, 'photo');
    expect(find.text('Đổi ảnh'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Túi bánh ngọt'), findsOneWidget);
    expect(find.text('Chưa có ảnh'), findsNothing);
  });

  testWidgets('the form checks the name and prices before sending', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api());
    fakeAuth.token = 'saved-session';
    await openTemplates(tester);
    await tapText(tester, 'Thêm túi mẫu');

    await fillForm(tester, name: ' ', original: '30000', sale: '35000');
    await tapText(tester, 'Lưu túi mẫu');
    expect(find.text('Nhập tên túi.'), findsOneWidget);
    expect(find.text('Giá bán không được cao hơn giá gốc.'), findsOneWidget);

    await fillForm(tester, original: '3000000', sale: '0');
    await tapText(tester, 'Lưu túi mẫu');
    expect(find.text('Giá tối đa 2.000.000đ.'), findsOneWidget);
    expect(find.text('Nhập giá, ví dụ 29000.'), findsOneWidget);
    expect(adapter.requests.where((r) => r.method == 'POST' && r.path == _base), isEmpty);
  });

  testWidgets('an owner edits prices and stops selling a template', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api(templates: [templateJson()]));
    fakeAuth.token = 'saved-session';
    await openTemplates(tester);

    await tester.tap(find.text('Túi bánh mì cuối ngày'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Giá bán (đ)'), '25000');
    await tapText(tester, 'Lưu thay đổi');
    final patch = adapter.requests.singleWhere((r) => r.method == 'PATCH');
    expect([patch.path, (patch.data as Map)['salePrice']], ['$_base/t-1', 25000]);
    expect(find.text('Đã lưu túi mẫu.'), findsOneWidget);

    await tapText(tester, 'Ngừng bán túi này');
    await tapText(tester, 'Ngừng bán');
    expect(adapter.requests.where((r) => r.path == '$_base/t-1/archive'), hasLength(1));
    expect(find.text('Bán lại túi này'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('25.000đ'), findsOneWidget);
    expect(find.text('Ngừng bán'), findsOneWidget);
  });

  for (final (code, status, message) in [
    ('PAYLOAD_TOO_LARGE', 413, 'Ảnh lớn hơn 5 MB. Chọn ảnh khác.'),
    ('UNSUPPORTED_IMAGE_TYPE', 415, 'Chỉ nhận ảnh JPG hoặc PNG.'),
    ('SERVICE_UNAVAILABLE', 503, 'Máy chủ chưa lưu được ảnh. Thử lại sau ít phút.'),
  ]) {
    testWidgets('a refused photo ($code) says why and keeps the old one', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(
        api(
          templates: [templateJson()],
          reply: {
            'PUT $_base/t-1/photo': FakeReply(status, {'code': code, 'message': 'x'}),
          },
        ),
      );
      fakeAuth.token = 'saved-session';
      await openTemplates(tester);
      await tester.tap(find.text('Túi bánh mì cuối ngày'));
      await tester.pumpAndSettle();

      await tapText(tester, 'Thêm ảnh');
      await tapText(tester, 'Chụp ảnh');
      expect(find.text(message), findsOneWidget);
      expect(find.text('Thêm ảnh'), findsOneWidget);
    });
  }

  testWidgets('a duplicate name is explained', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(
      api(
        reply: {
          'POST $_base': const FakeReply(409, {'code': 'TEMPLATE_NAME_CONFLICT', 'message': 'x'}),
        },
      ),
    );
    fakeAuth.token = 'saved-session';
    await openTemplates(tester);
    await tapText(tester, 'Thêm túi mẫu');
    await fillForm(tester);
    await tapText(tester, 'Lưu túi mẫu');

    expect(find.text('Quán đã có túi mẫu trùng tên này.'), findsOneWidget);
    expect(find.text('Thêm túi mẫu'), findsWidgets); // still the add form
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await useFakeApi(api(templates: [templateJson(archived: true, hasPhoto: true)]));
    fakeAuth.token = 'saved-session';
    await openTemplates(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Túi bánh mì cuối ngày'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('leaving the form', () {
    Future<void> openEdit(WidgetTester tester) async {
      usePhoneScreen(tester);
      await useFakeApi(api(templates: [templateJson()]));
      fakeAuth.token = 'saved-session';
      await openTemplates(tester);
      await tester.tap(find.text('Túi bánh mì cuối ngày'));
      await tester.pumpAndSettle();
    }

    testWidgets('unsaved edits ask first: stay keeps them, discard leaves', (tester) async {
      await openEdit(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Giá bán (đ)'), '25000');
      await tester.pump();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Bỏ thay đổi chưa lưu?'), findsOneWidget);
      await tester.tap(find.text('Ở lại'));
      await tester.pumpAndSettle();
      expect(find.text('Sửa túi mẫu'), findsOneWidget);
      expect(find.text('25000'), findsOneWidget);

      await tester.tap(find.textContaining('Xong'));
      await tester.pumpAndSettle();
      expect(find.text('Bỏ thay đổi chưa lưu?'), findsOneWidget);
      await tester.tap(find.text('Bỏ'));
      await tester.pumpAndSettle();
      expect(find.text('Sửa túi mẫu'), findsNothing);
    });

    testWidgets('a clean form leaves without asking', (tester) async {
      await openEdit(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Bỏ thay đổi chưa lưu?'), findsNothing);
      expect(find.text('Sửa túi mẫu'), findsNothing);
    });
  });
}
