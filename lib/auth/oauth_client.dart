import 'dart:convert';

import 'package:bookmark_xporter/models/token_set.dart';
import 'package:http/http.dart' as http;

const oauthScopes = 'tweet.read users.read bookmark.read offline.access';
const desktopRedirectUri = 'http://127.0.0.1:17823/callback';
const iosRedirectUri = 'bookmarkexport://callback';

class OAuthStateException implements Exception {
  OAuthStateException(this.message);
  final String message;

  @override
  String toString() => message;
}

class OAuthCancelledException implements Exception {
  @override
  String toString() => 'Sign-in was cancelled.';
}

Uri authorizationUri({
  required String clientId,
  required String redirectUri,
  required String challenge,
  required String state,
}) {
  return Uri.https('x.com', '/i/oauth2/authorize', {
    'response_type': 'code',
    'client_id': clientId,
    'redirect_uri': redirectUri,
    'scope': oauthScopes,
    'state': state,
    'code_challenge': challenge,
    'code_challenge_method': 'S256',
  });
}

String parseCallback(Uri uri, {required String expectedState}) {
  final error = uri.queryParameters['error'];
  if (error == 'access_denied') {
    throw OAuthCancelledException();
  }
  if (error != null) {
    throw OAuthStateException('X sign-in failed: $error');
  }
  final state = uri.queryParameters['state'];
  final code = uri.queryParameters['code'];
  if (state != expectedState) {
    throw OAuthStateException('Sign-in state did not match. Try again.');
  }
  if (code == null || code.isEmpty) {
    throw OAuthStateException('X did not return an authorization code.');
  }
  return code;
}

class OAuthClient {
  OAuthClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;

  Future<TokenSet> exchangeCode({
    required String clientId,
    required String code,
    required String redirectUri,
    required String verifier,
  }) {
    return _tokenRequest({
      'grant_type': 'authorization_code',
      'code': code,
      'redirect_uri': redirectUri,
      'code_verifier': verifier,
      'client_id': clientId,
    });
  }

  Future<TokenSet> refresh({
    required String clientId,
    required String refreshToken,
  }) {
    return _tokenRequest({
      'grant_type': 'refresh_token',
      'refresh_token': refreshToken,
      'client_id': clientId,
    });
  }

  Future<TokenSet> _tokenRequest(Map<String, String> body) async {
    final response = await _http.post(
      Uri.parse('https://api.x.com/2/oauth2/token'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: body,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw OAuthStateException(
        'X token request failed with HTTP ${response.statusCode}.',
      );
    }
    return TokenSet.fromTokenResponse(
      jsonDecode(response.body) as Map<String, Object?>,
    );
  }
}
