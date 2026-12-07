import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/di/injection.dart';
import 'package:vuangon_vuahoi/core/constants/themes/app_theme.dart';
import 'package:dio/dio.dart';
import 'package:vuangon_vuahoi/features/pickup/presentation/bloc/pickup_bloc.dart';
import 'package:vuangon_vuahoi/features/pickup/presentation/screens/pickup_scan_screen.dart';
import 'package:vuangon_vuahoi/features/pickup/presentation/widgets/camera_scanner.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/pickup_fixtures.dart';
import '../../helpers/test_di.dart';

/// Stands in for the camera: a button that "scans" a QR, and a flag showing whether the camera is on.
class FakeScanner {
  bool active = true;
  late void Function(String) scan;

  Widget build(BuildContext context, {required bool active, required void Function(String code) onCode}) {
    this.active = active;
    scan = onCode;
    return const SizedBox.expand(key: Key('fake-camera'));
  }
}

Future<(FakeHttpAdapter, FakeScanner)> open(
  WidgetTester tester,
  Object? Function(RequestOptions) api, {
  Size size = const Size(1080, 2400),
  double dpr = 3.0,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = dpr;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final adapter = await useFakeApi(api);
  final scanner = FakeScanner();
  await tester.pumpWidget(ScreenUtilInit(
    designSize: const Size(360, 800),
    minTextAdapt: true,
    splitScreenMode: true,
    builder: (_, _) => MaterialApp(
      theme: buildTheme(),
      home: BlocProvider(
        create: (_) => sl<PickupBloc>(param1: 'store-1'),
        child: PickupScanScreen(scannerBuilder: scanner.build),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return (adapter, scanner);
}

Future<void> typeCode(WidgetTester tester, String code) async {
  await tester.enterText(find.byType(TextField), code);
  await tester.pump();
  await tester.scrollUntilVisible(find.text('Kiểm tra mã'), 100, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Kiểm tra mã'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('typing the backup code (lowercase, spaced) checks it and shows the buyer, bag and amount', (tester) async {
    final (adapter, _) = await open(tester, fakePickupApi());

    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Kiểm tra mã')).onPressed, isNull);
    await typeCode(tester, '7k3m 9qxp');

    expect(adapter.last.path, '/store/store-1/pickups/verify');
    expect((adapter.last.data as Map)['code'], '7K3M9QXP');
    expect(find.text('Hợp lệ'), findsOneWidget);
    expect(find.text('Trần Thị Lan'), findsOneWidget);
    expect(find.text('0987 654 321'), findsOneWidget);
    expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
    expect(find.text('Thu 60.000đ tại quầy'), findsOneWidget);
  });

  testWidgets('a scan opens the sheet and pauses the camera; the same code scanned again sends one request', (tester) async {
    final (adapter, scanner) = await open(tester, fakePickupApi());
    expect(scanner.active, isTrue);

    scanner.scan('qr-content');
    scanner.scan('qr-content');
    await tester.pumpAndSettle();

    expect(adapter.requests.where((r) => r.path.endsWith('/verify')), hasLength(1));
    expect(find.text('Hợp lệ'), findsOneWidget);
    expect(scanner.active, isFalse);

    scanner.scan('another'); // camera still delivers frames; the open ticket wins
    await tester.pumpAndSettle();
    expect(adapter.requests.where((r) => r.path.endsWith('/verify')), hasLength(1));

    await tester.tapAt(const Offset(10, 10)); // dismiss the sheet
    await tester.pumpAndSettle();
    expect(scanner.active, isTrue);
  });

  testWidgets('confirm with a smaller quantity sends it, then offers to scan the next ticket', (tester) async {
    final (adapter, _) = await open(tester, fakePickupApi());
    await typeCode(tester, '7K3M9QXP');

    await tester.tap(find.byTooltip('Giảm số túi'));
    await tester.pump();
    expect(find.text('Thu 30.000đ tại quầy'), findsOneWidget);
    await tester.tap(find.text('Xác nhận đã giao'));
    await tester.pumpAndSettle();

    expect(adapter.last.path, '/store/store-1/pickups/res-1/confirm');
    expect((adapter.last.data as Map)['quantity'], 1);
    expect(find.text('Đã xác nhận giao'), findsOneWidget);
    await tester.tap(find.text('Quét vé tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Đã xác nhận giao'), findsNothing);
    expect(find.text('Quét vé'), findsOneWidget); // back on the scanner
  });

  testWidgets('quantity cannot go above what was reserved', (tester) async {
    await open(tester, fakePickupApi(verify: pickupJson(quantity: 1)));
    await typeCode(tester, '7K3M9QXP');

    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.add)).onPressed, isNull);
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.remove)).onPressed, isNull);
  });

  testWidgets('early: asks before handing over', (tester) async {
    final (adapter, _) = await open(
      tester,
      fakePickupApi(verify: pickupJson(state: 'early', startsIn: const Duration(hours: 1))),
    );
    await typeCode(tester, '7K3M9QXP');
    expect(find.text('Chưa tới giờ nhận'), findsOneWidget);

    await tester.tap(find.text('Xác nhận đã giao'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Vẫn giao túi cho khách?'), findsOneWidget);
    expect(adapter.requests.where((r) => r.path.endsWith('/confirm')), isEmpty);

    await tester.tap(find.text('Không'));
    await tester.pumpAndSettle();
    expect(adapter.requests.where((r) => r.path.endsWith('/confirm')), isEmpty);

    await tester.tap(find.text('Xác nhận đã giao'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vẫn giao'));
    await tester.pumpAndSettle();
    expect(adapter.requests.where((r) => r.path.endsWith('/confirm')), hasLength(1));
    expect(find.text('Đã xác nhận giao'), findsOneWidget);
  });

  for (final (state, status, label) in [
    ('expired', 'reserved', 'Đã quá giờ nhận'),
    ('already_picked', 'picked_up', 'Vé đã được nhận'),
    ('cancelled', 'cancelled', 'Vé đã hủy'),
  ]) {
    testWidgets('$state: says so and offers no confirm button', (tester) async {
      await open(tester, fakePickupApi(verify: pickupJson(state: state, status: status)));
      await typeCode(tester, '7K3M9QXP');

      expect(find.text(label), findsOneWidget);
      expect(find.text('Xác nhận đã giao'), findsNothing);
      expect(find.text('Đóng'), findsOneWidget);
    });
  }

  testWidgets('the same code scanned again right after the sheet closes reopens it', (tester) async {
    final (adapter, scanner) = await open(tester, fakePickupApi());
    scanner.scan('qr-content');
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10)); // dismiss the sheet
    await tester.pumpAndSettle();

    scanner.scan('qr-content'); // well within 3 seconds
    await tester.pumpAndSettle();

    expect(adapter.requests.where((r) => r.path.endsWith('/verify')), hasLength(2));
    expect(find.text('Hợp lệ'), findsOneWidget);
  });

  testWidgets('unpaid: says so with a muted line and no confirm button', (tester) async {
    await open(tester, fakePickupApi(verify: pickupJson(state: 'unpaid', status: 'pending_payment')));
    await typeCode(tester, '7K3M9QXP');

    expect(find.text('Chưa thanh toán'), findsOneWidget);
    expect(find.text('Khách chưa thanh toán online cho vé này. Chưa giao túi.'), findsOneWidget);
    expect(find.text('Xác nhận đã giao'), findsNothing);
    expect(find.text('Đóng'), findsOneWidget);
  });

  testWidgets('an unknown state never allows confirm', (tester) async {
    await open(tester, fakePickupApi(verify: pickupJson(state: 'something_new')));
    await typeCode(tester, '7K3M9QXP');

    expect(find.text('Không xác định được vé'), findsOneWidget);
    expect(find.text('Xác nhận đã giao'), findsNothing);
    expect(find.text('Đóng'), findsOneWidget);
  });

  testWidgets('confirm answering 409 PAYMENT_PENDING shows the unpaid message', (tester) async {
    await open(
      tester,
      fakePickupApi(confirm: const FakeReply(409, {'code': 'PAYMENT_PENDING', 'message': 'x'})),
    );
    await typeCode(tester, '7K3M9QXP');
    await tester.tap(find.text('Xác nhận đã giao'));
    await tester.pumpAndSettle();

    expect(find.text('Khách chưa thanh toán online cho vé này. Chưa giao túi.'), findsOneWidget);
  });

  testWidgets('another phone confirmed first: the sheet says so and stays', (tester) async {
    await open(
      tester,
      fakePickupApi(confirm: const FakeReply(409, {'code': 'ALREADY_PICKED_UP', 'message': 'x'})),
    );
    await typeCode(tester, '7K3M9QXP');
    await tester.tap(find.text('Xác nhận đã giao'));
    await tester.pumpAndSettle();

    expect(find.text('Vé này vừa được xác nhận trên máy khác.'), findsOneWidget);
    expect(find.text('Xác nhận đã giao'), findsOneWidget); // button is back, nothing was marked done
  });

  testWidgets('a ticket of another store: 404 shows a message, no sheet, and the field keeps the text', (tester) async {
    await open(tester, fakePickupApi(verify: const FakeReply(404, {'code': 'RESERVATION_NOT_FOUND', 'message': 'x'})));
    await typeCode(tester, '7K3M9QXP');

    expect(find.text('Không tìm thấy vé này ở quán của bạn. Kiểm tra lại mã.'), findsOneWidget);
    expect(find.text('Hợp lệ'), findsNothing);
    expect(find.text('7K3M9QXP'), findsOneWidget);
    // retrying the same code goes through (a failed lookup is not debounced)
    await tester.tap(find.text('Kiểm tra mã'));
    await tester.pumpAndSettle();
  });

  testWidgets('camera unavailable: explains and points to the manual field', (tester) async {
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(360, 800),
      builder: (_, _) => const MaterialApp(home: Scaffold(body: ScannerUnavailable(denied: true))),
    ));
    expect(find.text('Chưa cho phép dùng camera'), findsOneWidget);
    expect(find.textContaining('nhập mã 8 ký tự'), findsOneWidget);
  });

  testWidgets('result sheet and scanner fit a small phone with large text', (tester) async {
    await open(
      tester,
      fakePickupApi(verify: pickupJson(state: 'early', startsIn: const Duration(hours: 1))),
      size: const Size(640, 1136),
      dpr: 2.0,
      textScale: 2.0,
    );
    expect(tester.takeException(), isNull);
    await typeCode(tester, '7K3M9QXP');
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Xác nhận đã giao'));
    await tester.pumpAndSettle();
    expect(find.text('Xác nhận đã giao'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
