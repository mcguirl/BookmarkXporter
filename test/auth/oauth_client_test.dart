import 'dart:convert';

import 'package:bookmark_xporter/auth/oauth_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('authorization URI includes PKCE and bookmark scopes', () {
    final uri = authorizationUri(
      clientId: 'abc',
      redirectUri: 'http://127.0.0.1:17823/callback',
      challenge: 'challenge',
      state: 'state',
    );
    expect(uri.host, 'x.com');
    expect(uri.queryParameters['code_challenge_method'], 'S256');
    expect(
      uri.queryParameters['scope'],
      'tweet.read users.read bookmark.read offline.access',
    );
  });

  test('rejects a callback whose state does not match', () {
    expect(
      () => parseCallback(
        Uri.parse('http://127.0.0.1:17823/callback?code=c&state=other'),
        expectedState: 'state',
      ),
      throwsA(isA<OAuthStateException>()),
    );
  });

  test('exchanges a code for tokens', () async {
    final client = OAuthClient(
      httpClient: MockClient((request) async {
        expect(request.url.path, '/2/oauth2/token');
        return http.Response(
          jsonEncode({
            'access_token': 'access',
            'refresh_token': 'refresh',
            'expires_in': 7200,
          }),
          200,
        );
      }),
    );

    final tokens = await client.exchangeCode(
      clientId: 'abc',
      code: 'code',
      redirectUri: desktopRedirectUri,
      verifier: 'verifier',
    );
    expect(tokens.accessToken, 'access');
    expect(tokens.refreshToken, 'refresh');
  });

  test('refresh failure surfaces as an OAuth error', () async {
    final client = OAuthClient(
      httpClient: MockClient((request) async => http.Response('nope', 400)),
    );
    expect(
      () => client.refresh(clientId: 'abc', refreshToken: 'refresh'),
      throwsA(isA<OAuthStateException>()),
    );
  });
}
