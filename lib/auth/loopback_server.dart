import 'dart:async';
import 'dart:io';

class LoopbackTimeoutException implements Exception {
  @override
  String toString() => 'Sign-in timed out. Try again.';
}

class LoopbackServer {
  LoopbackServer({this.port = 17823});

  final int port;
  HttpServer? _server;

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  }

  Future<Uri> waitForCallback({
    Duration timeout = const Duration(minutes: 2),
  }) async {
    final server = _server;
    if (server == null) {
      throw StateError('Loopback server is not running.');
    }

    final completer = Completer<Uri>();
    late final StreamSubscription<HttpRequest> subscription;
    subscription = server.listen((request) async {
      final uri = request.requestedUri;
      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.html
        ..write(
          '<!DOCTYPE html><html><body><p>You can close this window and return to BookmarkXporter.</p></body></html>',
        );
      await request.response.close();
      if (!completer.isCompleted && uri.path == '/callback') {
        completer.complete(uri);
      }
    });

    try {
      return await completer.future.timeout(timeout);
    } on TimeoutException {
      throw LoopbackTimeoutException();
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }
}
