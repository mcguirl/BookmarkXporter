import 'dart:convert';

import 'package:bookmark_xporter/api/x_api_client.dart';
import 'package:bookmark_xporter/api/x_api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('maps 401, 402, 403, and 429 responses', () async {
    Future<void> expectStatus(
      int status,
      Matcher matcher, {
      String body = '{}',
    }) {
      final client = XApiClient(
        accessToken: 'token',
        httpClient: MockClient((request) async => http.Response(body, status)),
      );
      return expectLater(client.getMe(), throwsA(matcher));
    }

    await expectStatus(401, isA<UnauthorizedException>());
    await expectStatus(402, isA<CreditsException>());
    await expectStatus(403, isA<BookmarkPermissionException>());
    await expectStatus(429, isA<RateLimitException>());
  });

  test('does not treat a successful post body containing credit as a credits error', () async {
    final client = XApiClient(
      accessToken: 'token',
      httpClient: MockClient((request) async {
        return http.Response(
          jsonEncode({
            'data': [
              {'id': '1', 'text': 'buy credits later', 'author_id': 'u1'},
            ],
            'includes': {
              'users': [
                {'id': 'u1', 'username': 'author', 'name': 'Author'},
              ],
            },
          }),
          200,
        );
      }),
    );

    final page = await client.getBookmarks(userId: 'me');
    expect(page.items.single.text, 'buy credits later');
  });
}
