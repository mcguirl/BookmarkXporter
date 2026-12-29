import 'dart:convert';
import 'dart:io';

import 'package:bookmark_xporter/auth/oauth_client.dart';
import 'package:bookmark_xporter/auth/token_store.dart';
import 'package:bookmark_xporter/export/export_service.dart';
import 'package:bookmark_xporter/models/token_set.dart';
import 'package:bookmark_xporter/models/x_account.dart';
import 'package:bookmark_xporter/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> postJson(String id) => {
  'id': id,
  'text': 'hello',
  'author_id': 'u1',
  'created_at': '2026-01-01T00:00:00.000Z',
  'lang': 'en',
};

http.Response jsonResponse(Map<String, Object?> body, [int status = 200]) {
  return http.Response(jsonEncode(body), status);
}

Future<ExportService> serviceFor({
  required Directory dir,
  required MockClient client,
}) async {
  final tokens = MemoryTokenStore();
  final settings = MemorySettingsStore();
  await settings.setClientId('client');
  await tokens.save(
    account: const XAccount(id: '1', username: 'matt', name: 'Matt'),
    tokens: TokenSet(
      accessToken: 'access',
      refreshToken: 'refresh',
      expiresAtEpochMs: DateTime.now().millisecondsSinceEpoch + 3_600_000,
    ),
  );
  return ExportService(
    tokenStore: tokens,
    settingsStore: settings,
    oauthClient: OAuthClient(httpClient: client),
    httpClient: client,
    exportDirectory: () async => dir.path,
  );
}

void main() {
  const account = XAccount(id: '1', username: 'matt', name: 'Matt');

  test(
    'empty bookmarks still write three files with no truncation warning',
    () async {
      final dir = await Directory.systemTemp.createTemp('bx-empty');
      addTearDown(() => dir.delete(recursive: true));
      final client = MockClient((request) async {
        if (request.url.path == '/2/users/me') {
          return jsonResponse({
            'data': {'id': '1', 'username': 'matt', 'name': 'Matt'},
          });
        }
        return jsonResponse({'data': <Object>[]});
      });

      final result = await (await serviceFor(
        dir: dir,
        client: client,
      )).exportAccount(account);

      expect(result.postCount, 0);
      expect(result.partial, isFalse);
      expect(result.warnings, isEmpty);
      expect(File(result.jsonPath).existsSync(), isTrue);
      expect(File(result.csvPath).existsSync(), isTrue);
      expect(File(result.htmlPath).existsSync(), isTrue);
    },
  );

  test('partial export after a rate-limit stop is labeled partial', () async {
    final dir = await Directory.systemTemp.createTemp('bx-partial');
    addTearDown(() => dir.delete(recursive: true));
    var bookmarkCalls = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/2/users/me') {
        return jsonResponse({
          'data': {'id': '1', 'username': 'matt', 'name': 'Matt'},
        });
      }
      if (request.url.path.endsWith('/bookmarks') &&
          !request.url.path.contains('folders')) {
        bookmarkCalls += 1;
        if (bookmarkCalls == 1) {
          return jsonResponse({
            'data': [postJson('1')],
            'includes': {
              'users': [
                {'id': 'u1', 'username': 'author', 'name': 'Author'},
              ],
            },
            'meta': {'next_token': 'page2'},
          });
        }
        return http.Response(
          'rate limited',
          429,
          headers: {
            'x-rate-limit-reset':
                '${DateTime.now().millisecondsSinceEpoch ~/ 1000 - 1}',
          },
        );
      }
      return jsonResponse({'data': <Object>[]});
    });

    final result = await (await serviceFor(
      dir: dir,
      client: client,
    )).exportAccount(account);

    expect(result.partial, isTrue);
    expect(result.postCount, 1);
    expect(File(result.jsonPath).readAsStringSync(), contains('"id": "1"'));
  });
}
