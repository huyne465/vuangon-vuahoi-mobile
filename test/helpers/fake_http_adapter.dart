import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Lets [FakeHttpAdapter.respond] answer with a status other than 200.
class FakeReply {
  const FakeReply(this.status, [this.body]);
  final int status;
  final Object? body;
}

/// Stands in for the network in tests: records every request and answers with
/// JSON from [respond] (a body, a [FakeReply], or throw to fail the request).
/// Set [offline] to simulate no connection.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter([this.respond]);

  final Object? Function(RequestOptions options)? respond;
  final List<RequestOptions> requests = [];
  bool offline = false;

  /// Return a future for requests that should stay pending until it completes (e.g. a `Completer`'s).
  Future<void>? Function(RequestOptions options)? gate;

  RequestOptions get last => requests.last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    await gate?.call(options);
    if (offline) throw DioException.connectionError(requestOptions: options, reason: 'offline');
    final reply = respond?.call(options) ?? const <String, Object?>{};
    final (status, body) = reply is FakeReply ? (reply.status, reply.body) : (200, reply);
    return ResponseBody.fromString(
      body is String ? body : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [body is String ? 'text/html' : Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
