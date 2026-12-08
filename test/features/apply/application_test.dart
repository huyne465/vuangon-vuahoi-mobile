import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vuangon_vuahoi/app.dart';

import '../../helpers/application_fixtures.dart';
import '../../helpers/test_di.dart';

Finder navItem(String label) =>
    find.descendant(of: navBar, matching: find.text(label));
Finder field(String label) => find.widgetWithText(TextFormField, label);

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400); // 360×800
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void useSmallPhoneBigText(WidgetTester tester) {
  tester.view.physicalSize = const Size(640, 1136); // 320×568
  tester.view.devicePixelRatio = 2.0;
  tester.platformDispatcher.textScaleFactorTestValue = 2.0;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Signed in, on the account tab.
Future<FakeSellerApi> openAccount(
  WidgetTester tester, {
  FakeSellerApi? seller,
}) async {
  final api = seller ?? FakeSellerApi();
  await useFakeApi(api.call);
  fakeAuth.token = 'saved-session';
  await tester.pumpWidget(const VnvhApp());
  await tester.pumpAndSettle();
  await tester.tap(navItem('Tài khoản'));
  await tester.pumpAndSettle();
  return api;
}

Future<void> show(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pump();
}

Future<void> openForm(WidgetTester tester) async {
  await show(tester, find.text('Đăng ký bán hàng'));
  await tester.tap(find.text('Đăng ký bán hàng'));
  await tester.pumpAndSettle();
}

Future<void> fillStepOne(WidgetTester tester) async {
  await tester.enterText(field('Tên quán'), 'Tiệm Bánh Nắng');
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Bánh').last);
  await tester.pumpAndSettle();
  await tester.enterText(field('Địa chỉ'), '12 Lê Lợi, Bến Nghé');
  await tester.enterText(field('Số điện thoại'), '0912 345 678');
  await show(tester, find.text('Tiếp tục'));
  await tester.tap(find.text('Tiếp tục'));
  await tester.pumpAndSettle();
}

Future<void> addPhoto(WidgetTester tester) async {
  final add = find.textContaining('Thêm ảnh');
  await show(tester, add.first);
  await tester.tap(add.first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Chọn từ thư viện'));
  await tester.pumpAndSettle();
}

Future<void> fillStepTwoAndSend(WidgetTester tester) async {
  await tester.enterText(field('Số GPKD hoặc mã số thuế'), '0312345678');
  await addPhoto(tester);
  await show(tester, find.text('Tôi đồng ý Điều khoản đối tác'));
  await tester.tap(find.text('Tôi đồng ý Điều khoản đối tác'));
  await tester.pump();
  await show(tester, find.text('Gửi hồ sơ'));
  await tester.tap(find.text('Gửi hồ sơ'));
  await tester.pumpAndSettle();
}

void main() {
  group('entry on the account tab', () {
    testWidgets('shown without a store', (tester) async {
      usePhoneScreen(tester);
      await openAccount(tester);
      await show(tester, find.text('Đăng ký bán hàng'));
      expect(find.text('Đăng ký bán hàng'), findsOneWidget);
    });

    testWidgets('hidden once the account has a store', (tester) async {
      usePhoneScreen(tester);
      final api = await openAccount(
        tester,
        seller: FakeSellerApi(stores: [membershipJsonForTest()]),
      );
      expect(find.text('Đăng ký bán hàng'), findsNothing);
      expect(api, isNotNull);
    });

    testWidgets('shows where the latest application stands', (tester) async {
      usePhoneScreen(tester);
      await openAccount(
        tester,
        seller: FakeSellerApi(application: applicationJson()),
      );
      await show(tester, find.text('Chờ duyệt'));
      expect(find.text('Chờ duyệt'), findsOneWidget);
    });
  });

  group('form', () {
    testWidgets(
      'step 1 validation blocks next, step 2 can go back with answers kept',
      (tester) async {
        usePhoneScreen(tester);
        await openAccount(tester);
        await openForm(tester);
        expect(find.text('BƯỚC 1/2'), findsOneWidget);

        await show(tester, find.text('Tiếp tục'));
        await tester.tap(find.text('Tiếp tục'));
        await tester.pumpAndSettle();
        expect(find.text('BƯỚC 1/2'), findsOneWidget);
        expect(find.text('Nhập tên quán.'), findsOneWidget);
        expect(find.text('Chọn loại quán.'), findsOneWidget);
        expect(find.text('Nhập địa chỉ.'), findsOneWidget);
        expect(find.text('Nhập số điện thoại của quán.'), findsOneWidget);

        await tester.enterText(field('Tên quán'), 'Tiệm Bánh Nắng');
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bánh').last);
        await tester.pumpAndSettle();
        await tester.enterText(field('Địa chỉ'), '12 Lê Lợi');
        await tester.enterText(field('Số điện thoại'), '123'); // too short
        await show(tester, find.text('Tiếp tục'));
        await tester.tap(find.text('Tiếp tục'));
        await tester.pumpAndSettle();
        expect(find.textContaining('9–11 chữ số'), findsOneWidget);
        expect(find.text('BƯỚC 1/2'), findsOneWidget);

        await tester.enterText(field('Số điện thoại'), '0912 345 678');
        await tester.tap(find.text('Tiếp tục'));
        await tester.pumpAndSettle();
        expect(find.text('BƯỚC 2/2'), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.text('BƯỚC 1/2'), findsOneWidget);
        expect(find.text('Tiệm Bánh Nắng'), findsOneWidget);
      },
    );

    testWidgets('step 2 needs the tax code, a photo and the terms', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final api = await openAccount(tester);
      await openForm(tester);
      await fillStepOne(tester);

      await show(tester, find.text('Gửi hồ sơ'));
      await tester.tap(find.text('Gửi hồ sơ'));
      await tester.pumpAndSettle();
      expect(find.text('Nhập số GPKD hoặc mã số thuế.'), findsOneWidget);
      expect(find.text('Thêm ít nhất 1 ảnh món.'), findsOneWidget);
      expect(
        find.text('Đồng ý Điều khoản đối tác để gửi hồ sơ.'),
        findsOneWidget,
      );
      expect(api.application, isNull);

      await tester.tap(find.text('Đọc Điều khoản đối tác'));
      expect(
        fakeLauncher.opened.single,
        Uri.parse('https://vnvh.huybuu.site/partner-terms'),
      );
    });

    testWidgets('sending shows the pending screen and clears the draft', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final api = await openAccount(tester);
      await openForm(tester);
      await fillStepOne(tester);
      expect(
        (await SharedPreferences.getInstance()).getString(
          'store_application_draft_v1',
        ),
        contains('Tiệm Bánh Nắng'),
      );

      await fillStepTwoAndSend(tester);

      expect(find.text('Đang chờ duyệt'), findsOneWidget);
      expect(find.textContaining('1–2 ngày làm việc'), findsOneWidget);
      expect(find.text('08/12/2026'), findsOneWidget);
      expect(api.application?['name'], 'Tiệm Bánh Nắng');
      expect(
        (await SharedPreferences.getInstance()).getString(
          'store_application_draft_v1',
        ),
        isNull,
      );
    });

    for (final (code, message) in [
      ('APPLICATION_PENDING', 'Bạn đã có hồ sơ đang chờ duyệt'),
      ('ALREADY_SELLER', 'Tài khoản này đã có quán'),
    ]) {
      testWidgets('409 $code reads in Vietnamese', (tester) async {
        usePhoneScreen(tester);
        await openAccount(tester, seller: FakeSellerApi()..submitError = code);
        await openForm(tester);
        await fillStepOne(tester);
        await fillStepTwoAndSend(tester);
        expect(find.textContaining(message), findsOneWidget);
        expect(
          find.text('Gửi hồ sơ'),
          findsOneWidget,
        ); // still on the form, can retry
      });
    }

    testWidgets('a saved draft comes back', (tester) async {
      usePhoneScreen(tester);
      await useFakeApi(FakeSellerApi().call);
      SharedPreferences.setMockInitialValues({
        'store_application_draft_v1':
            '{"name":"Quán Nháp","category":"cafe","address":"","district":"","phone":"","description":"","taxCode":""}',
      });
      fakeAuth.token = 'saved-session';
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();
      await tester.tap(navItem('Tài khoản'));
      await tester.pumpAndSettle();
      await openForm(tester);
      expect(find.text('Quán Nháp'), findsOneWidget);
      expect(find.text('Cà phê'), findsOneWidget);
    });
  });

  group('status', () {
    testWidgets('rejected shows the note; resubmit opens the form pre-filled', (
      tester,
    ) async {
      usePhoneScreen(tester);
      await openAccount(
        tester,
        seller: FakeSellerApi(
          application: applicationJson(
            status: 'rejected',
            adminNote: 'Ảnh món bị mờ',
          ),
        ),
      );
      await show(tester, find.text('Bị từ chối'));
      await tester.tap(find.text('Đăng ký bán hàng'));
      await tester.pumpAndSettle();
      expect(find.text('Hồ sơ bị từ chối'), findsOneWidget);
      expect(find.text('Ảnh món bị mờ'), findsOneWidget);

      await tester.tap(find.text('Sửa và gửi lại'));
      await tester.pumpAndSettle();
      expect(find.text('BƯỚC 1/2'), findsOneWidget);
      expect(find.text('Tiệm Bánh Nắng'), findsOneWidget);
      expect(find.text('12 Lê Lợi'), findsOneWidget);
    });

    testWidgets(
      'approved: "Vào Quán của tôi" brings the store tab and opens it',
      (tester) async {
        usePhoneScreen(tester);
        // The account still lacks the store (as if /me was loaded before the approval).
        final api = await openAccount(
          tester,
          seller: FakeSellerApi(application: applicationJson()),
        );
        expect(navItem('Quán của tôi'), findsNothing);
        api.approve();

        await show(tester, find.text('Chờ duyệt'));
        await tester.tap(find.text('Đăng ký bán hàng'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Kiểm tra lại'));
        await tester.pumpAndSettle();
        expect(find.text('Quán đã được duyệt'), findsOneWidget);
        expect(navItem('Quán của tôi'), findsNothing); // /me not refreshed yet

        await tester.tap(find.text('Vào Quán của tôi'));
        await tester.pumpAndSettle();
        expect(navItem('Quán của tôi'), findsOneWidget);
        expect(
          find.text('12 Lê Lợi, Quận 1'),
          findsOneWidget,
        ); // the store tab's content
      },
    );
  });

  group('small phone, large text', () {
    testWidgets('form steps and status do not overflow', (tester) async {
      useSmallPhoneBigText(tester);
      await openAccount(
        tester,
        seller: FakeSellerApi(
          application: applicationJson(
            status: 'rejected',
            adminNote: 'Ảnh món bị mờ, thêm ảnh rõ hơn.',
          ),
        ),
      );
      await show(tester, find.text('Bị từ chối'));
      await tester.tap(find.text('Đăng ký bán hàng'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await show(tester, find.text('Sửa và gửi lại'));
      await tester.tap(find.text('Sửa và gửi lại'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull); // step 1, pre-filled

      await show(tester, find.text('Tiếp tục'));
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();
      expect(find.text('BƯỚC 2/2'), findsOneWidget);
      await addPhoto(tester);
      await addPhoto(tester);
      await show(tester, find.text('Gửi hồ sơ'));
      await tester.tap(find.text('Gửi hồ sơ'));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
      ); // step 2 with errors and two photos
    });

    testWidgets('pending and approved status do not overflow', (tester) async {
      useSmallPhoneBigText(tester);
      final api = await openAccount(
        tester,
        seller: FakeSellerApi(application: applicationJson()),
      );
      await show(tester, find.text('Chờ duyệt'));
      await tester.tap(find.text('Đăng ký bán hàng'));
      await tester.pumpAndSettle();
      expect(find.text('Đang chờ duyệt'), findsOneWidget);
      expect(tester.takeException(), isNull);

      api.approve();
      await tester.tap(find.byTooltip('Kiểm tra lại'));
      await tester.pumpAndSettle();
      expect(find.text('Vào Quán của tôi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

Map<String, Object?> membershipJsonForTest() => {
  'id': 'store-1',
  'slug': 'tiem-banh-nang',
  'name': 'Tiệm Bánh Nắng',
  'role': 'owner',
};
