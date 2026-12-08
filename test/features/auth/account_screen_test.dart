import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_auth_datasource.dart';
import '../../helpers/test_di.dart';

Finder field(String label) => find.widgetWithText(TextFormField, label);

/// Scrolls the screen's list (the outermost on-screen scroller) until [finder] is in view.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 100, scrollable: find.byType(Scrollable).first);
  // Visible is not enough: with large text the app bar can still cover an item at the edge.
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pump(); // lay out the new scroll position
}

Future<void> openAccountTab(WidgetTester tester) async {
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: navBar, matching: find.text('Tài khoản')));
  await tester.pumpAndSettle();
}

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('signs in with an emailed code, saves name and phone, then signs out', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(fallback: fakeCatalogApi([])));
    await openAccountTab(tester);

    await tester.enterText(field('Email'), 'an@example.com');
    await tester.tap(find.text('Gửi mã'));
    await tester.pumpAndSettle();
    expect(fakeAuth.codeSentTo, 'an@example.com');
    expect(find.textContaining('Mã đã gửi tới an@example.com'), findsOneWidget);

    await tester.enterText(field('Mã trong email'), FakeAuthDataSource.validCode);
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Thông tin nhận túi'), findsOneWidget); // new account: no profile yet

    await tester.enterText(field('Họ và tên'), 'Nguyễn Văn An');
    await tester.enterText(field('Số điện thoại'), '0912345678');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    final saved = api.requests.singleWhere((r) => r.method == 'PUT' && r.uri.path == '/me/profile');
    expect(saved.headers['Authorization'], 'Bearer token-for-an@example.com');
    expect(find.text('Nguyễn Văn An'), findsOneWidget);
    expect(find.text('0912 345 678'), findsOneWidget);

    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập để giữ túi'), findsOneWidget);
    expect(field('Email'), findsOneWidget); // a fresh form, not the old code step
  });

  testWidgets('a wrong code says so; the right one still works', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(fallback: fakeCatalogApi([])));
    await openAccountTab(tester);
    await tester.enterText(field('Email'), 'an@example.com');
    await tester.tap(find.text('Gửi mã'));
    await tester.pumpAndSettle();

    await tester.enterText(field('Mã trong email'), '000000');
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mã không đúng hoặc đã hết hạn'), findsOneWidget);

    await tester.enterText(field('Mã trong email'), FakeAuthDataSource.validCode);
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Thông tin nhận túi'), findsOneWidget);
  });

  testWidgets('store staff and reviewers sign in with a password', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(
      profile: {'fullName': 'Chủ quán', 'phone': '+84987654321'},
      fallback: fakeCatalogApi([]),
    ));
    await openAccountTab(tester);

    await tester.tap(find.text('Đăng nhập bằng mật khẩu'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email'), 'quan@example.com');
    await tester.enterText(field('Mật khẩu'), 'wrong');
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Email hoặc mật khẩu không đúng.'), findsOneWidget);

    await tester.enterText(field('Mật khẩu'), FakeAuthDataSource.validPassword);
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Chủ quán'), findsOneWidget);
  });

  testWidgets('the password can be shown and hidden', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(fallback: fakeCatalogApi([])));
    await openAccountTab(tester);
    await tester.tap(find.text('Đăng nhập bằng mật khẩu'));
    await tester.pumpAndSettle();

    bool obscured() => tester.widget<EditableText>(find.descendant(of: field('Mật khẩu'), matching: find.byType(EditableText))).obscureText;
    expect(obscured(), isTrue);
    await tester.tap(find.byTooltip('Hiện mật khẩu'));
    await tester.pump();
    expect(obscured(), isFalse);
    await tester.tap(find.byTooltip('Ẩn mật khẩu'));
    await tester.pump();
    expect(obscured(), isTrue);
  });

  testWidgets('checks the form before sending anything', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(fallback: fakeCatalogApi([])));
    await openAccountTab(tester);

    await tester.enterText(field('Email'), 'an@example');
    await tester.tap(find.text('Gửi mã'));
    await tester.pumpAndSettle();
    expect(find.text('Email chưa đúng, ví dụ: ten@gmail.com'), findsOneWidget);
    expect(fakeAuth.codeSentTo, isNull);

    await tester.enterText(field('Email'), 'an@example.com');
    await tester.tap(find.text('Gửi mã'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Mã trong email'), FakeAuthDataSource.validCode);
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Họ và tên'), 'An');
    await tester.enterText(field('Số điện thoại'), '0212345678'); // a landline
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Nhập số di động Việt Nam, ví dụ 0912 345 678.'), findsOneWidget);
    expect(api.requests.where((r) => r.method == 'PUT'), isEmpty);
  });

  testWidgets('a session saved on the phone opens on the account; the profile can be edited', (tester) async {
    usePhoneScreen(tester);
    await useFakeApi(fakeMeApi(profile: {'fullName': 'An', 'phone': '+84912345678'}, fallback: fakeCatalogApi([])));
    fakeAuth.token = 'saved-session';
    await openAccountTab(tester);
    expect(find.text('An'), findsOneWidget);

    await tester.tap(find.text('Sửa thông tin'));
    await tester.pumpAndSettle();
    final phone = tester.widget<EditableText>(find.descendant(of: field('Số điện thoại'), matching: find.byType(EditableText)));
    expect(phone.controller.text, '0912 345 678'); // pre-filled as people write it
    await tester.enterText(field('Họ và tên'), 'Nguyễn Văn An');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(find.text('Sửa thông tin'), findsOneWidget); // back on the account
    expect(find.text('Đã lưu thông tin.'), findsOneWidget);
    expect(find.text('Nguyễn Văn An'), findsOneWidget);
  });

  testWidgets('when the account cannot load, offers a retry', (tester) async {
    usePhoneScreen(tester);
    final api = await useFakeApi(fakeMeApi(fallback: fakeCatalogApi([])));
    fakeAuth.token = 'saved-session';
    api.offline = true;
    await openAccountTab(tester);
    expect(find.text('Chưa tải được tài khoản'), findsOneWidget);

    api.offline = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Thông tin nhận túi'), findsOneWidget);
  });

  testWidgets('sign-in and profile forms fit a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136); // 320×568
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await useFakeApi(fakeMeApi(fallback: fakeCatalogApi([])));
    await openAccountTab(tester);
    expect(tester.takeException(), isNull);

    // Large text pushes the fields below the fold (more so with the wide test font): scroll, as the user would.
    await scrollTo(tester, field('Email'));
    await tester.enterText(field('Email'), 'an@example.com');
    await scrollTo(tester, find.text('Gửi mã'));
    await tester.tap(find.text('Gửi mã'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull); // code step: help text, field, two links

    await scrollTo(tester, field('Mã trong email'));
    await tester.enterText(field('Mã trong email'), FakeAuthDataSource.validCode);
    await scrollTo(tester, find.text('Đăng nhập'));
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull); // profile form
    await scrollTo(tester, find.text('Lưu'));
    expect(find.text('Lưu').hitTestable(), findsOneWidget);
  });
}
