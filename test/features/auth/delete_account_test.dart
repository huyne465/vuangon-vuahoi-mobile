import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/constants/config/env.dart';
import 'package:vuangon_vuahoi/features/reservations/domain/pickup_reminders.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_auth_datasource.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/test_di.dart';
import 'account_screen_test.dart' show openAccountTab, scrollTo, usePhoneScreen;

Object? Function(RequestOptions options) _api(Object? Function() onDelete) {
  final me = fakeMeApi(profile: {'fullName': 'An', 'phone': '+84912345678'}, fallback: fakeCatalogApi([]));
  return (options) => options.method == 'DELETE' && options.path == '/me' ? onDelete() : me(options);
}

Future<void> openSettings(WidgetTester tester) async {
  await openAccountTab(tester);
  await scrollTo(tester, find.text('Cài đặt'));
  await tester.tap(find.text('Cài đặt'));
  await tester.pumpAndSettle();
}

Future<void> openDeleteScreen(WidgetTester tester) async {
  await openSettings(tester);
  await tester.tap(find.text('Xóa tài khoản'));
  await tester.pumpAndSettle();
}

Finder get _codeField => find.widgetWithText(TextFormField, 'Mã trong email');

/// On the delete screen: sends the code and types [code].
Future<void> sendAndType(WidgetTester tester, String code) async {
  await tester.tap(find.text('Gửi mã xác nhận'));
  await tester.pumpAndSettle();
  await tester.enterText(_codeField, code);
}

Iterable<RequestOptions> _deletes(FakeHttpAdapter api) => api.requests.where((r) => r.method == 'DELETE');

void main() {
  testWidgets('Tài khoản has a Cài đặt entry with a chevron; Settings holds Xóa tài khoản, the account does not', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openAccountTab(tester);
    await scrollTo(tester, find.text('Cài đặt'));
    expect(find.text('Xóa tài khoản'), findsNothing);
    expect(find.text('Đăng xuất'), findsOneWidget);
    expect(find.descendant(of: find.widgetWithText(ListTile, 'Cài đặt'), matching: find.byIcon(Icons.chevron_right)), findsOneWidget);

    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    expect(find.text('Xóa tài khoản'), findsOneWidget);
    expect(find.byType(ListTile), findsOneWidget); // nothing speculative
  });

  testWidgets('says what happens, sends a code, deletes only after the code is verified, then lands on Khám phá', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);
    fakeReminders.scheduled['r1'] = ReminderPlan(id: 1, reservationId: 'r1', at: DateTime.utc(2030), title: 't', body: 'b');

    expect(find.textContaining('Vé chưa nhận sẽ bị hủy'), findsOneWidget);
    expect(find.textContaining('Tên, số điện thoại và email'), findsOneWidget);
    expect(find.textContaining('Không thể hoàn tác'), findsOneWidget);
    expect(_codeField, findsNothing);

    await tester.tap(find.text('Gửi mã xác nhận'));
    await tester.pumpAndSettle();
    expect(fakeAuth.reauthCodeSentTo, 'an@example.com');
    expect(_deletes(api), isEmpty); // a code is not a delete
    expect(find.textContaining('Mã đã gửi tới an@example.com'), findsOneWidget);

    await tester.enterText(_codeField, FakeAuthDataSource.validCode);
    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();

    expect(_deletes(api).single.uri.path, '/me');
    expect(fakeReminders.scheduled, isEmpty);
    expect(fakeAuth.token, isNull);
    expect(find.text('Đã xóa tài khoản'), findsOneWidget);
    expect(find.text('Xóa tài khoản'), findsNothing);
    expect(find.text('Khám phá'), findsWidgets); // back on the discover tab
  });

  testWidgets('a wrong code says so and never calls DELETE /me', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);

    await sendAndType(tester, '000000');
    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mã không đúng hoặc đã hết hạn'), findsOneWidget);
    expect(_deletes(api), isEmpty);
    expect(fakeAuth.token, 'saved-session');

    await tester.enterText(_codeField, FakeAuthDataSource.validCode); // the right one still works
    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();
    expect(_deletes(api), hasLength(1));
    expect(fakeAuth.token, isNull);
  });

  testWidgets('resend unlocks after 60 seconds', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);
    await tester.tap(find.text('Gửi mã xác nhận'));
    await tester.pumpAndSettle();
    expect(fakeAuth.reauthCodesSent, 1);

    await scrollTo(tester, find.textContaining('Gửi lại mã'));
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'Gửi lại mã (sau 60 giây)')).onPressed, isNull);
    await tester.pump(const Duration(seconds: 61));
    await tester.tap(find.widgetWithText(TextButton, 'Gửi lại mã'));
    await tester.pumpAndSettle();
    expect(fakeAuth.reauthCodesSent, 2);
  });

  testWidgets('REAUTH_REQUIRED asks to send a new code, and a new code then works', (tester) async {
    usePhoneScreen(tester);
    var stale = true;
    final api = await useFakeApi(_api(() => stale
        ? const FakeReply(401, {'code': 'REAUTH_REQUIRED', 'message': 'old'})
        : const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);

    await sendAndType(tester, FakeAuthDataSource.validCode);
    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cần xác nhận lại bằng mã mới'), findsOneWidget);
    expect(find.text('Gửi mã xác nhận'), findsOneWidget); // back to the first step
    expect(fakeAuth.token, isNotNull);

    stale = false;
    await sendAndType(tester, FakeAuthDataSource.validCode);
    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();
    expect(_deletes(api), hasLength(2));
    expect(fakeAuth.token, isNull);
  });

  testWidgets('503 after a good code keeps the screen with a retry that skips the code', (tester) async {
    usePhoneScreen(tester);
    var down = true;
    final api = await useFakeApi(_api(() => down ? const FakeReply(503, {'code': 'SERVICE_UNAVAILABLE', 'message': 'busy'}) : const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);
    fakeReminders.scheduled['r1'] = ReminderPlan(id: 1, reservationId: 'r1', at: DateTime.utc(2030), title: 't', body: 'b');

    await sendAndType(tester, FakeAuthDataSource.validCode);
    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Máy chủ đang bận'), findsOneWidget);
    expect(fakeAuth.token, isNotNull);
    expect(fakeReminders.scheduled, isNotEmpty);

    down = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(_deletes(api), hasLength(2));
    expect(fakeAuth.token, isNull);
    expect(find.text('Đã xóa tài khoản'), findsOneWidget);
  });

  testWidgets('a network error stays too', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);

    fakeAuth.offline = true;
    await tester.tap(find.text('Gửi mã xác nhận'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kiểm tra kết nối mạng'), findsOneWidget);
    expect(_deletes(api), isEmpty);
  });

  testWidgets('"Giữ tài khoản" sends nothing and goes back to Settings', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openDeleteScreen(tester);

    await tester.tap(find.text('Giữ tài khoản'));
    await tester.pumpAndSettle();
    expect(_deletes(api), isEmpty);
    expect(fakeAuth.reauthCodeSentTo, isNull);
    expect(find.text('Xóa tài khoản'), findsOneWidget); // the Settings entry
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
      ('Hướng dẫn xóa tài khoản', accountDeletionUrl),
    ]) {
      await scrollTo(tester, find.text(label));
      await tester.tap(find.text(label));
      expect(fakeLauncher.opened.last, Uri.parse(url));
    }
    expect(fakeLauncher.opened.map((u) => u.toString()), [
      'https://vnvh.huybuu.site/privacy',
      'https://vnvh.huybuu.site/terms',
      'https://vnvh.huybuu.site/support',
      'https://vnvh.huybuu.site/account-deletion',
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

  testWidgets('Settings and both delete steps fit a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136); // 320×568
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await useFakeApi(_api(() => const FakeReply(204)));
    fakeAuth.token = 'saved-session';
    await openSettings(tester);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Xóa tài khoản'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await scrollTo(tester, find.text('Gửi mã xác nhận'));
    await tester.tap(find.text('Gửi mã xác nhận'));
    await tester.pumpAndSettle();
    await tester.enterText(_codeField, '000000');
    await scrollTo(tester, find.text('Xóa vĩnh viễn'));
    await tester.tap(find.text('Xóa vĩnh viễn'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Giữ tài khoản'));
    expect(find.text('Giữ tài khoản').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
