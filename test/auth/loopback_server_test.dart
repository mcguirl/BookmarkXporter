import 'dart:io';

import 'package:bookmark_xporter/auth/loopback_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('returns the callback URI from the local listener', () async {
    final server = LoopbackServer(port: 17824);
    await server.start();
    addTearDown(server.stop);

    final pending = server.waitForCallback(timeout: const Duration(seconds: 5));
    final client = HttpClient();
    addTearDown(client.close);
    final request = await client.getUrl(
      Uri.parse('http://127.0.0.1:17824/callback?code=abc&state=xyz'),
    );
    final response = await request.close();
    expect(response.statusCode, 200);

    final callback = await pending;
    expect(callback.queryParameters['code'], 'abc');
    expect(callback.queryParameters['state'], 'xyz');
  });
}
