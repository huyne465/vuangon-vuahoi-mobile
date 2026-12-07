import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/constants/config/env.dart';
import 'package:vuangon_vuahoi/features/reservations/domain/pickup_reminders.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/test_di.dart';
import 'account_screen_test.dart' show openAccountTab, scrollTo, usePhoneScreen;

Object? Function(RequestOptions options) _api(Object? Function() onDelete) {
  final me = fakeMeApi(profile: {'fullName': 'An', 'phone': '+84912345678'}, fallback: fakeCatalogApi([]));
  return (options) => options.method == 'DELETE' && options.path == '/me' ? onDelete() : me(options);
}

Future<void> openDeleteScreen(WidgetTester tester) async {
  await openAccountTab(tester);
  await scrollTo(tester, find.text('Xóa tài khoản'));
  await tester.tap(find.text('Xóa tài khoản'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('says what happens, then deletes: signed out, reminders cleared, message shown', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);
    fakeReminders.scheduled['r1'] = ReminderPlan(id: 1, reservationId: 'r1', at: DateTime.utc(2030), title: 't', body: 'b');

    expect(find.textContaining('Vé chưa nhận sẽ bị hủy'), findsOneWidget);
    expect(find.textContaining('Tên, số điện thoại và email'), findsOneWidget);
    expect(find.textContaining('Không thể hoàn tác'), findsOneWidget);
    expect(api.requests.where((r) => r.method == 'DELETE'), isEmpty);

    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();

    expect(api.requests.where((r) => r.method == 'DELETE').single.uri.path, '/me');
    expect(fakeReminders.scheduled, isEmpty);
    expect(fakeAuth.token, isNull);
    expect(find.text('Đăng nhập để giữ túi'), findsOneWidget);
    expect(find.text('Đã xóa tài khoản.'), findsOneWidget);
  });

  testWidgets('503 stays on the screen with the reason and a retry that works', (tester) async {
    usePhoneScreen(tester);
    var down = true;
    await useFakeApi(_api(() => down ? const FakeReply(503, {'code': 'SERVICE_UNAVAILABLE', 'message': 'busy'}) : const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);
    fakeReminders.scheduled['r1'] = ReminderPlan(id: 1, reservationId: 'r1', at: DateTime.utc(2030), title: 't', body: 'b');

    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Máy chủ đang bận'), findsOneWidget);
    expect(fakeAuth.token, 'saved-session'); // still signed in
    expect(fakeReminders.scheduled, isNotEmpty);

    down = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(fakeAuth.token, isNull);
    expect(find.text('Đã xóa tài khoản.'), findsOneWidget);
  });

  testWidgets('a network error stays too', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);

    api.offline = true;
    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kiểm tra kết nối mạng'), findsOneWidget);
    expect(fakeAuth.token, 'saved-session');
  });

  testWidgets('"Giữ tài khoản" sends nothing and goes back', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);

    await tester.tap(find.text('Giữ tài khoản'));
    await tester.pumpAndSettle();
    expect(api.requests.where((r) => r.method == 'DELETE'), isEmpty);
    expect(find.text('Sửa thông tin'), findsOneWidget); // back on the account
    expect(fakeAuth.token, 'saved-session');
  });

  testWidgets('links open the right pages and the version shows, signed in and out', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(_api(() => const FakeReply(204)));
    await openAccountTab(tester); // signed out
    for (final (label, url) in [
      ('Chính sách quyền riêng tư', privacyUrl),
      ('Điều khoản sử dụng', termsUrl),
      ('Hỗ trợ', supportUrl),
    ]) {
      await scrollTo(tester, find.text(label));
      await tester.tap(find.text(label));
      expect(fakeLauncher.opened.last, Uri.parse(url));
    }
    expect(fakeLauncher.opened.map((u) => u.toString()), [
      'https://vnvh.huybuu.site/privacy',
      'https://vnvh.huybuu.site/terms',
      'https://vnvh.huybuu.site/support',
    ]);
    await scrollTo(tester, find.text('Phiên bản 1.2.3 (45)'));
    expect(find.text('Phiên bản 1.2.3 (45)'), findsOneWidget);
    expect(find.text('Xóa tài khoản'), findsNothing); // nothing to delete while signed out

    await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openAccountTab(tester);
    await scrollTo(tester, find.text('Hỗ trợ'));
    expect(find.text('Hỗ trợ'), findsOneWidget);
    expect(find.text('Phiên bản 1.2.3 (45)'), findsOneWidget);
  });

  testWidgets('the confirmation fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136); // 320×568
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await useFakeApi(_api(() => const FakeReply(503, {'code': 'SERVICE_UNAVAILABLE', 'message': 'busy'})));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);
    expect(tester.takeException(), isNull);

    await scrollTo(tester, find.text('Xóa vĩnh viễn'));
    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Giữ tài khoản'));
    expect(find.text('Giữ tài khoản').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
