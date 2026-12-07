import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/abstracts/base_remote_datasource.dart';
import 'package:vuangon_vuahoi/core/abstracts/base_repository.dart';
import 'package:vuangon_vuahoi/core/error/failures.dart';
import 'package:vuangon_vuahoi/core/network/dio_client.dart';

import '../../helpers/fake_http_adapter.dart';

/// The smallest datasource + repository pair, to exercise the shared error path
/// a real feature goes through: Dio → safeCall → guard → Either.
class _NameSource extends BaseRemoteDataSource {
  _NameSource(super.dio);
  Future<String> name() => safeCall(() => dio.get('/name'), (data) => (data as Map)['name'] as String);
}

class _NameRepo with BaseRepository {
  _NameRepo(this.source);
  final _NameSource source;
  Future<Either<Failure, String>> name() => guard(source.name);
}

_NameRepo _repo(FakeHttpAdapter adapter) =>
    _NameRepo(_NameSource(buildDio(baseUrl: 'https://api.test', accessToken: () => null)..httpClientAdapter = adapter));

void main() {
  test('a good answer comes back as Right', () async {
    final result = await _repo(FakeHttpAdapter((_) => {'name': 'Lò Bánh Mây Chiều'})).name();

    expect(result, const Right<Failure, String>('Lò Bánh Mây Chiều'));
  });

  test('an API error becomes a ServerFailure that keeps the backend code', () async {
    final adapter = FakeHttpAdapter((_) => const FakeReply(404, {'code': 'NOT_FOUND', 'message': 'listing not found'}));

    final result = await _repo(adapter).name();

    expect(result, const Left<Failure, String>(ServerFailure('listing not found', code: 'NOT_FOUND', statusCode: 404)));
  });

  test('no connection becomes a NetworkFailure', () async {
    final result = await _repo(FakeHttpAdapter()..offline = true).name();

    expect(result.fold((f) => f, (_) => null), isA<NetworkFailure>());
  });

  test('a response we cannot parse becomes an UnexpectedFailure instead of crashing the bloc', () async {
    final result = await _repo(FakeHttpAdapter((_) => {'nom': 42})).name();

    expect(result.fold((f) => f, (_) => null), isA<UnexpectedFailure>());
  });
}
