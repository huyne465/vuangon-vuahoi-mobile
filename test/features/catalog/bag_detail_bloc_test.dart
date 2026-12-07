import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/abstracts/base_state.dart';
import 'package:vuangon_vuahoi/core/error/failures.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/entities/bag.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/entities/bag_query.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/usecases/get_bag_usecase.dart';
import 'package:vuangon_vuahoi/features/catalog/presentation/bloc/bag_detail_bloc.dart';
import 'package:vuangon_vuahoi/features/catalog/presentation/bloc/bag_detail_event.dart';

import '../../helpers/catalog_fixtures.dart';

class _FakeCatalog implements CatalogRepository {
  Either<Failure, Bag> reply = Right(bag(quantityLeft: 2));
  String? asked;

  @override
  Future<Either<Failure, Bag>> getBag(String id) async {
    asked = id;
    return reply;
  }

  @override
  Future<Either<Failure, List<Bag>>> getBags(BagQuery query) => throw UnimplementedError();
}

void main() {
  late _FakeCatalog catalog;
  BagDetailBloc build({Bag? initial}) {
    final bloc = BagDetailBloc(getBag: GetBagUsecase(catalog), id: 'bag-1', initial: initial);
    addTearDown(bloc.close);
    return bloc;
  }

  setUp(() => catalog = _FakeCatalog());

  test('shows the bag from the list at once, then the fresh copy', () async {
    final bloc = build(initial: bag(quantityLeft: 6));
    expect(bloc.state.bag!.quantityLeft, 6);

    bloc.add(const BagDetailRequested());

    await expectLater(
      bloc.stream.map((s) => (s.status, s.bag?.quantityLeft)),
      emitsInOrder([(Status.loading, 6), (Status.success, 2)]),
    );
    expect(catalog.asked, 'bag-1');
  });

  test('a network failure keeps the bag already shown', () async {
    catalog.reply = const Left(NetworkFailure('offline'));
    final bloc = build(initial: bag());

    bloc.add(const BagDetailRequested());
    final failed = await bloc.stream.firstWhere((s) => s.status == Status.failure);

    expect(failed.bag, isNotNull);
    expect(failed.isGone, isFalse);
  });

  test('a bag the API no longer knows is gone, even if the list still had it', () async {
    catalog.reply = const Left(ServerFailure('bag not found', code: 'NOT_FOUND', statusCode: 404));
    final bloc = build(initial: bag());

    bloc.add(const BagDetailRequested());
    final failed = await bloc.stream.firstWhere((s) => s.status == Status.failure);

    expect(failed.isGone, isTrue);
  });
}
