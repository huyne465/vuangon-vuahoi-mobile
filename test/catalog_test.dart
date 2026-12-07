import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/catalog.dart';

import 'fixtures.dart';

class _JsonAdapter implements HttpClientAdapter {
  _JsonAdapter(this.body);
  final Object body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? s, Future<void>? c) async {
    last = options;
    return ResponseBody.fromString(jsonEncode(body), 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('Bag.fromJson reads the API shape', () {
    final bag = Bag.fromJson(bagJson());
    expect(bag.name, 'Túi bánh mì cuối ngày');
    expect(bag.store.name, 'Lò Bánh Mây Chiều');
    expect(bag.discountPercent, 59);
    expect(bag.pickupWindow, '19:00–21:00');
    expect(bag.available, isTrue);
  });

  test('CatalogApi.bags sends the filters as query parameters', () async {
    final adapter = _JsonAdapter({'date': '2026-12-07', 'items': [bagJson()]});
    final api = CatalogApi(Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = adapter);

    final bags = await api.bags(category: 'bakery', sort: BagSort.priceAsc, q: 'banh');

    expect(adapter.last!.uri.queryParameters, {'category': 'bakery', 'sort': 'price_asc', 'q': 'banh'});
    expect(bags.single.id, 'bag-1');
  });
}
