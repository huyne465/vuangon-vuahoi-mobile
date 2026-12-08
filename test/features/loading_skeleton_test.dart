import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:vuangon_vuahoi/app.dart';
import 'package:vuangon_vuahoi/core/constants/routes/app_routes.dart';

import '../helpers/auth_fixtures.dart';
import '../helpers/catalog_fixtures.dart';
import '../helpers/reservation_fixtures.dart';
import '../helpers/test_di.dart';

const _profile = {'fullName': 'Trần Thị Bé', 'phone': '+84912345678'};

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Object? Function(RequestOptions) api() =>
    fakeMeApi(profile: _profile, fallback: fakeReservationsApi(tickets: [ticketJson()], fallback: fakeCatalogApi([bagJson()])));

/// Shimmer never settles, so step time instead of `pumpAndSettle` while a skeleton shows.
Future<void> step(WidgetTester tester) => tester.pump(const Duration(milliseconds: 100));

Future<void> goTo(WidgetTester tester, String tab) async {
  await tester.tap(find.descendant(of: navBar, matching: find.text(tab)));
  await step(tester);
}

/// `Skeletonizer` is a factory for a private class, so match by type test.
final skeleton = find.byWidgetPredicate((w) => w is Skeletonizer);

void expectSkeleton(Matcher count) {
  expect(skeleton, count);
  expect(find.byType(CircularProgressIndicator), findsNothing);
}

void main() {
  testWidgets('Khám phá: skeleton of 3 bag cards, then the list; a refresh keeps the list', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api());
    var hold = Completer<void>();
    adapter.gate = (o) => o.path == '/catalog/bags' ? hold.future : null;
    await tester.pumpWidget(const VnvhApp());
    await step(tester);

    expectSkeleton(findsOneWidget);
    expect(find.byType(Card), findsAtLeastNWidgets(2)); // 3 are built; the lazy list lays out the ones near the screen
    expect(find.bySemanticsLabel('Đang tải'), findsOneWidget);
    expect(find.text('Túi bánh mì cuối ngày'), findsNothing); // real content not there yet
    hold.complete();
    await tester.pumpAndSettle();
    expect(skeleton, findsNothing);
    expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);

    hold = Completer<void>(); // pull to refresh: data stays, thin progress bar only
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(skeleton, findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Túi bánh mì cuối ngày'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('bag detail without the list copy: skeleton, then the bag', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api());
    final hold = Completer<void>();
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    adapter.gate = (o) => o.path == '/catalog/bags/bag-1' ? hold.future : null;
    GoRouter.of(tester.element(find.byType(Scaffold).first)).push(AppRoutes.bag('bag-1'));
    await step(tester);
    await step(tester);

    expectSkeleton(findsOneWidget);
    expect(find.bySemanticsLabel('Đang tải'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();
    expect(skeleton, findsNothing);
    expect(find.text('Trong túi có gì'), findsOneWidget);
  });

  testWidgets('Vé của tôi: skeleton of 3 tickets, then the list; a refresh keeps it', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api());
    fakeAuth.token = 'saved-session';
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    var hold = Completer<void>();
    adapter.gate = (o) => o.path == '/me/reservations' ? hold.future : null;
    await goTo(tester, 'Vé của tôi');
    await step(tester);

    expectSkeleton(findsOneWidget);
    expect(find.descendant(of: find.byType(ListView), matching: find.byType(InkWell)), findsNWidgets(3));
    expect(find.bySemanticsLabel('Đang tải'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();
    expect(skeleton, findsNothing);
    expect(find.text('Sắp tới'), findsOneWidget);

    hold = Completer<void>();
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(skeleton, findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Sắp tới'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('ticket without one in hand: skeleton, then the ticket', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api());
    fakeAuth.token = 'saved-session';
    final hold = Completer<void>();
    await tester.pumpWidget(const VnvhApp());
    await tester.pumpAndSettle();
    adapter.gate = (o) => o.path == '/me/reservations/res-1' ? hold.future : null;
    GoRouter.of(tester.element(find.byType(Scaffold).first)).push(AppRoutes.ticket('res-1'));
    await step(tester);
    await step(tester);

    expectSkeleton(findsOneWidget);
    expect(find.bySemanticsLabel('Đang tải'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();
    expect(skeleton, findsNothing);
    expect(find.text('Mã dự phòng'), findsOneWidget);
  });

  testWidgets('Tài khoản: skeleton of the account while /me loads, then the account', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api());
    fakeAuth.token = 'saved-session';
    final hold = Completer<void>();
    adapter.gate = (o) => o.path == '/me' ? hold.future : null;
    await tester.pumpWidget(const VnvhApp());
    await step(tester);
    await goTo(tester, 'Tài khoản');

    expectSkeleton(findsOneWidget);
    expect(find.bySemanticsLabel('Đang tải'), findsOneWidget);
    expect(find.text('Trần Thị Bé'), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(skeleton, findsNothing);
    expect(find.text('Trần Thị Bé'), findsOneWidget);
  });

  testWidgets('reduced motion: the skeleton does not animate', (tester) async {
    usePhoneScreen(tester);
    final adapter = await useFakeApi(api());
    final hold = Completer<void>();
    adapter.gate = (o) => o.path == '/catalog/bags' ? hold.future : null;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const VnvhApp());
    await step(tester);

    expect(skeleton, findsOneWidget);
    await tester.pumpAndSettle(); // would time out if a shimmer kept running
    hold.complete();
    await tester.pumpAndSettle();
  });
}
