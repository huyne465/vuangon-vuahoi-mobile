import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/abstracts/base_state.dart';
import 'package:vuangon_vuahoi/core/error/failures.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/entities/bag.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/entities/bag_query.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/usecases/get_bags_usecase.dart';
import 'package:vuangon_vuahoi/features/catalog/presentation/bloc/discover_bloc.dart';
import 'package:vuangon_vuahoi/features/catalog/presentation/bloc/discover_event.dart';

import '../../helpers/catalog_fixtures.dart';
import '../../helpers/fake_location.dart';

/// Records what the bloc asked for; [answer] decides each reply.
class _FakeCatalog implements CatalogRepository {
  final asked = <BagQuery>[];
  Future<Either<Failure, List<Bag>>> Function(BagQuery query) answer = (_) async => Right([bag()]);

  @override
  Future<Either<Failure, List<Bag>>> getBags(BagQuery query) {
    asked.add(query);
    return answer(query);
  }

  @override
  Future<Either<Failure, Bag>> getBag(String id) => throw UnimplementedError();
}

void main() {
  late _FakeCatalog catalog;
  late DiscoverBloc bloc;

  setUp(() {
    catalog = _FakeCatalog();
    bloc = DiscoverBloc(getBags: GetBagsUsecase(catalog), location: FakeDeviceLocation());
  });
  tearDown(() => bloc.close());

  test("loads today's bags: loading, then success", () async {
    bloc.add(const DiscoverRequested());

    await expectLater(
      bloc.stream.map((s) => (s.status, s.bags?.length)),
      emitsInOrder([(Status.loading, null), (Status.success, 1)]),
    );
    expect(catalog.asked.single, const BagQuery());
  });

  test('a failed reload keeps the bags already on screen', () async {
    bloc.add(const DiscoverRequested());
    await bloc.stream.firstWhere((s) => s.status == Status.success);
    catalog.answer = (_) async => const Left(NetworkFailure('offline'));

    bloc.add(const DiscoverRequested());
    final failed = await bloc.stream.firstWhere((s) => s.status == Status.failure);

    expect(failed.failure, isA<NetworkFailure>());
    expect(failed.bags, hasLength(1));
  });

  test('filters replace category and sort but keep the search text', () async {
    bloc.add(const DiscoverSearchChanged('banh'));
    await bloc.stream.firstWhere((s) => s.status == Status.success);

    bloc.add(const DiscoverFiltersChanged(category: 'bakery', sort: BagSort.priceAsc));
    await bloc.stream.firstWhere((s) => s.status == Status.success);

    expect(catalog.asked.last, const BagQuery(category: 'bakery', sort: BagSort.priceAsc, q: 'banh'));
  });

  test('typing fast sends one request, once the user pauses', () {
    fakeAsync((time) {
      // Built inside fakeAsync so the debounce timer runs on fake time.
      final bloc = DiscoverBloc(getBags: GetBagsUsecase(catalog), location: FakeDeviceLocation());
      bloc.add(const DiscoverSearchChanged('b'));
      time.elapse(const Duration(milliseconds: 100));
      bloc.add(const DiscoverSearchChanged('ba'));
      time.elapse(const Duration(milliseconds: 100));
      bloc.add(const DiscoverSearchChanged('banh '));
      time.elapse(const Duration(milliseconds: 349));
      expect(catalog.asked, isEmpty);

      time.elapse(const Duration(milliseconds: 10));
      time.flushMicrotasks();
      expect(catalog.asked, [const BagQuery(q: 'banh')]);
      bloc.close(); // inside fake time, or its cancel futures never complete
      time.flushMicrotasks();
    });
  });

  test('the newest query wins when an older answer arrives late', () async {
    final slow = Completer<Either<Failure, List<Bag>>>();
    catalog.answer = (q) => q.category == 'bakery' ? slow.future : Future.value(Right([bag(id: 'dinner-1')]));

    bloc.add(const DiscoverFiltersChanged(category: 'bakery', sort: BagSort.soonest));
    await Future<void>.delayed(Duration.zero);
    bloc.add(const DiscoverFiltersChanged(category: 'dinner', sort: BagSort.soonest));
    final shown = await bloc.stream.firstWhere((s) => s.status == Status.success);
    slow.complete(Right([bag(id: 'bakery-1')]));
    await Future<void>.delayed(Duration.zero);

    expect(shown.bags!.single.id, 'dinner-1');
    expect(bloc.state.bags!.single.id, 'dinner-1');
    expect(bloc.state.query.category, 'dinner');
  });
}
