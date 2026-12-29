import 'dart:async';

import 'package:bookmark_xporter/api/x_api_client.dart';
import 'package:bookmark_xporter/auth/loopback_server.dart';
import 'package:bookmark_xporter/auth/oauth_client.dart';
import 'package:bookmark_xporter/auth/pkce.dart';
import 'package:bookmark_xporter/auth/token_store.dart';
import 'package:bookmark_xporter/models/x_account.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class MissingClientIdException implements Exception {
  @override
  String toString() => 'Add your X Client ID in Settings first.';
}

abstract class AuthCallbackWaiter {
  Future<Uri> waitForCallback({
    required Uri authorizationUri,
    Duration timeout = const Duration(minutes: 2),
  });
}

class DesktopCallbackWaiter implements AuthCallbackWaiter {
  DesktopCallbackWaiter({
    LoopbackServer? server,
    Future<bool> Function(Uri uri)? openUrl,
  }) : _server = server ?? LoopbackServer(),
       _openUrl = openUrl ?? _launch;

  final LoopbackServer _server;
  final Future<bool> Function(Uri uri) _openUrl;

  static Future<bool> _launch(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Future<Uri> waitForCallback({
    required Uri authorizationUri,
    Duration timeout = const Duration(minutes: 2),
  }) async {
    await _server.start();
    try {
      final opened = await _openUrl(authorizationUri);
      if (!opened) {
        throw OAuthStateException('Could not open the X sign-in page.');
      }
      return await _server.waitForCallback(timeout: timeout);
    } finally {
      await _server.stop();
    }
  }
}

class IosCallbackWaiter
    with WidgetsBindingObserver
    implements AuthCallbackWaiter {
  IosCallbackWaiter({Future<bool> Function(Uri uri)? openUrl})
    : _openUrl = openUrl ?? _launch;

  final Future<bool> Function(Uri uri) _openUrl;
  Completer<Uri>? _completer;

  static Future<bool> _launch(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Future<Uri> waitForCallback({
    required Uri authorizationUri,
    Duration timeout = const Duration(minutes: 2),
  }) async {
    _completer = Completer<Uri>();
    WidgetsBinding.instance.addObserver(this);
    try {
      final opened = await _openUrl(authorizationUri);
      if (!opened) {
        throw OAuthStateException('Could not open the X sign-in page.');
      }
      return await _completer!.future.timeout(timeout);
    } on TimeoutException {
      throw LoopbackTimeoutException();
    } finally {
      WidgetsBinding.instance.removeObserver(this);
      _completer = null;
    }
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final uri = routeInformation.uri;
    if (uri.scheme == 'bookmarkexport' &&
        _completer != null &&
        !_completer!.isCompleted) {
      _completer!.complete(uri);
      return true;
    }
    return false;
  }
}

class SignInService {
  SignInService({
    required this.tokenStore,
    required this.oauthClient,
    http.Client? httpClient,
    AuthCallbackWaiter? callbackWaiter,
    bool? useIosCallback,
  }) : _http = httpClient ?? http.Client(),
       _callbackWaiter =
           callbackWaiter ??
           ((useIosCallback ?? defaultTargetPlatform == TargetPlatform.iOS)
               ? IosCallbackWaiter()
               : DesktopCallbackWaiter());

  final TokenStore tokenStore;
  final OAuthClient oauthClient;
  final http.Client _http;
  final AuthCallbackWaiter _callbackWaiter;

  Future<XAccount> signIn({required String? clientId}) async {
    if (clientId == null || clientId.trim().isEmpty) {
      throw MissingClientIdException();
    }

    final pkce = createPkcePair();
    final redirectUri = defaultTargetPlatform == TargetPlatform.iOS
        ? iosRedirectUri
        : desktopRedirectUri;
    final authorize = authorizationUri(
      clientId: clientId.trim(),
      redirectUri: redirectUri,
      challenge: pkce.challenge,
      state: pkce.state,
    );
    final callback = await _callbackWaiter.waitForCallback(
      authorizationUri: authorize,
    );
    final code = parseCallback(callback, expectedState: pkce.state);
    final tokens = await oauthClient.exchangeCode(
      clientId: clientId.trim(),
      code: code,
      redirectUri: redirectUri,
      verifier: pkce.verifier,
    );
    final account = await XApiClient(
      accessToken: tokens.accessToken,
      httpClient: _http,
    ).getMe();
    await tokenStore.save(account: account, tokens: tokens);
    return account;
  }
}
