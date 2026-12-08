import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/core/constants/themes/app_theme.dart';
import 'package:vuangon_vuahoi/core/di/injection.dart';
import 'package:vuangon_vuahoi/features/pickup/presentation/bloc/pickup_bloc.dart';
import 'package:vuangon_vuahoi/features/pickup/presentation/screens/pickup_scan_screen.dart';
import 'package:vuangon_vuahoi/features/reservations/presentation/widgets/ticket_stamp.dart';

import '../../helpers/auth_fixtures.dart';
import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/pickup_fixtures.dart';
import '../../helpers/reservation_fixtures.dart';
import '../../helpers/test_di.dart';
import 'reserve_test.dart' show openBread, posts, usePhoneScreen;
import 'tickets_test.dart' show openTickets, scrollAndTap;

const _profile = {'fullName': 'Nguyễn Văn An', 'phone': '+84912345678'};

Future<FakeHttpAdapter> _bag(
  WidgetTester tester, {
  List<String>? methods,
  bool payments = true,
}) async {
  usePhoneScreen(tester);
  final api = await useFakeApi(
    fakeMeApi(
      profile: _profile,
      fallback: fakeReservationsApi(
        payments: payments,
        paymentMethods: methods,
        fallback: fakeCatalogApi([bagJson()]),
      ),
    ),
  );
  fakeAuth.token = 'saved-session';
  await openBread(tester);
  return api;
}

Future<void> _pickCash(WidgetTester tester) async {
  await _scrollToCards(tester);
  await tester.tap(find.text('Trả tiền mặt khi nhận túi'));
  await tester.pumpAndSettle();
}

/// Scrolls until the payment cards sit clear of the bottom bar.
Future<void> _scrollToCards(WidgetTester tester) async {
  await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
  await tester.pumpAndSettle();
}

void main() {
  group('booking block', () {
    for (final methods in [
      ['online'],
      ['cash'],
    ]) {
      testWidgets('one method (${methods.first}): no payment choice', (
        tester,
      ) async {
        await _bag(
          tester,
          methods: methods,
          payments: methods.first == 'online',
        );
        expect(find.text('Thanh toán online'), findsNothing);
        expect(find.text('Trả tiền mặt khi nhận túi'), findsNothing);
      });
    }

    testWidgets('both methods: two cards, online selected by default', (
      tester,
    ) async {
      await _bag(tester, methods: ['online', 'cash']);
      await _scrollToCards(tester);
      expect(find.text('VNPAY · giữ túi 5 phút để trả'), findsOneWidget);
      expect(find.text('Trả tại quầy, hủy được tới giờ nhận'), findsOneWidget);
      expect(
        find.byIcon(Icons.check_circle),
        findsOneWidget,
      ); // only the chosen card
      expect(find.text('Giữ túi & thanh toán'), findsOneWidget);

      await tester.tap(find.text('Trả tiền mặt khi nhận túi'));
      await tester.pumpAndSettle();
      expect(find.text('Đặt giữ 0đ'), findsOneWidget);
      await tester.tap(find.text('Thanh toán online'));
      await tester.pumpAndSettle();
      expect(find.text('Giữ túi & thanh toán'), findsOneWidget);
    });

    testWidgets('online chosen: payment screen as before', (tester) async {
      final api = await _bag(tester, methods: ['online', 'cash']);
      await tester.tap(find.text('Giữ túi & thanh toán'));
      await tester.pumpAndSettle();
      expect(posts(api.requests).single.data['paymentMethod'], 'online');
      expect(
        api.requests.where((r) => r.path == '/payments/res-1/checkout'),
        hasLength(1),
      );
      expect(find.text('Giả lập VNPay xong'), findsOneWidget);
    });

    testWidgets(
      'cash chosen: straight to a reserved ticket, no payment screen, can cancel',
      (tester) async {
        final api = await _bag(tester, methods: ['online', 'cash']);
        await _pickCash(tester);
        await tester.tap(find.text('Đặt giữ 0đ'));
        await tester.pumpAndSettle();

        expect(posts(api.requests).single.data, {
          'listingId': 'bag-1',
          'quantity': 1,
          'paymentMethod': 'cash',
        });
        expect(
          api.requests.where((r) => r.path.contains('/payments/')),
          isEmpty,
        );
        expect(find.text('Giả lập VNPay xong'), findsNothing);
        expect(find.text('Đã giữ túi cho bạn'), findsOneWidget);
        expect(find.text('ĐÃ GIỮ'), findsOneWidget);
        expect(
          tester.widget<TicketStamp>(find.byType(TicketStamp)).animate,
          isTrue,
        );
        await tester.ensureVisible(find.text('Trả tại quầy'));
        expect(find.text('29.000đ'), findsWidgets);
        expect(find.text('Hủy giữ túi'), findsOneWidget);
      },
    );

    testWidgets('320x568 text x2: no overflow on the booking block', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await useFakeApi(
        fakeMeApi(
          profile: _profile,
          fallback: fakeReservationsApi(
            payments: true,
            paymentMethods: ['online', 'cash'],
            fallback: fakeCatalogApi([bagJson()]),
          ),
        ),
      );
      fakeAuth.token = 'saved-session';
      await tester.pumpWidget(const VnvhApp());
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Còn 6 túi'),
        200,
        scrollable: mainList,
      );
      await scrollClearOfNavBar(tester, mainList, find.text('Còn 6 túi'));
      await tester.tap(find.text('Còn 6 túi'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Trả tiền mặt khi nhận túi'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trả tiền mặt khi nhận túi'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('tickets', () {
    Future<void> openOnly(
      WidgetTester tester,
      Map<String, dynamic> t,
      String chip,
    ) async {
      usePhoneScreen(tester);
      await useFakeApi(
        fakeMeApi(
          profile: _profile,
          fallback: fakeReservationsApi(
            tickets: [t],
            fallback: fakeCatalogApi([]),
          ),
        ),
      );
      fakeAuth.token = 'saved-session';
      await openTickets(tester);
      await tester.tap(find.text(chip));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'cash ticket: solid tag in the list; amount due and cancel until pickup',
      (tester) async {
        await openOnly(
          tester,
          ticketJson(quantity: 2, paymentMethod: 'cash'),
          'Tiền mặt',
        );
        await tester.ensureVisible(find.text('Trả tại quầy'));
        expect(find.text('Trả tại quầy'), findsOneWidget);
        expect(find.text('58.000đ'), findsWidgets);
        expect(find.text('Hủy giữ túi'), findsOneWidget);
      },
    );

    testWidgets('online paid ticket: tag Đã thanh toán, no cancel', (
      tester,
    ) async {
      await openOnly(
        tester,
        ticketJson(paymentMethod: 'online'),
        'Đã thanh toán',
      );
      await tester.ensureVisible(find.text('Số lượng giữ'));
      expect(find.text('Đã thanh toán qua VNPAY'), findsOneWidget);
      expect(find.text('Hủy giữ túi'), findsNothing);
    });

    testWidgets('320x568 text x2: no overflow on a cash ticket', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await useFakeApi(
        fakeMeApi(
          profile: _profile,
          fallback: fakeReservationsApi(
            tickets: [ticketJson(paymentMethod: 'cash')],
            fallback: fakeCatalogApi([]),
          ),
        ),
      );
      fakeAuth.token = 'saved-session';
      await openTickets(tester);
      await tester.scrollUntilVisible(
        find.text('Túi bánh mì cuối ngày'),
        100,
        scrollable: mainList,
      );
      await scrollClearOfNavBar(
        tester,
        mainList,
        find.text('Túi bánh mì cuối ngày'),
      );
      await tester.tap(find.text('Túi bánh mì cuối ngày'));
      await tester.pumpAndSettle();
      await scrollAndTap(tester, find.text('Hủy giữ túi'));
      expect(tester.takeException(), isNull);
    });
  });

  group('store pickup', () {
    Future<void> scan(WidgetTester tester, Object? verify) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await useFakeApi(fakePickupApi(verify: verify));
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          minTextAdapt: true,
          builder: (_, _) => MaterialApp(
            theme: buildTheme(),
            home: BlocProvider(
              create: (_) => sl<PickupBloc>(param1: 'store-1'),
              child: PickupScanScreen(
                scannerBuilder: (context, {required active, required onCode}) =>
                    const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '7K3M9QXP');
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Kiểm tra mã'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Kiểm tra mã'));
      await tester.pumpAndSettle();
    }

    testWidgets('cash ticket: collect cash before confirming', (tester) async {
      await scan(tester, pickupJson(paymentMethod: 'cash'));
      expect(find.text('Thu tiền mặt 60.000đ'), findsOneWidget);
      expect(find.text('Đã thanh toán online'), findsNothing);
      expect(find.text('Xác nhận đã giao'), findsOneWidget);
    });

    testWidgets('online ticket: already paid, nothing to collect', (
      tester,
    ) async {
      await scan(tester, pickupJson(paymentMethod: 'online'));
      expect(find.text('Đã thanh toán online'), findsOneWidget);
      expect(find.textContaining('Thu tiền mặt'), findsNothing);
    });
  });
}
