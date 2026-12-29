import 'dart:io';

import 'package:bookmark_xporter/api/x_api_client.dart';
import 'package:bookmark_xporter/api/x_api_exception.dart';
import 'package:bookmark_xporter/auth/oauth_client.dart';
import 'package:bookmark_xporter/auth/token_store.dart';
import 'package:bookmark_xporter/export/bookmark_collector.dart';
import 'package:bookmark_xporter/export/csv_writer.dart';
import 'package:bookmark_xporter/export/file_namer.dart';
import 'package:bookmark_xporter/export/html_writer.dart';
import 'package:bookmark_xporter/export/json_writer.dart';
import 'package:bookmark_xporter/models/export_result.dart';
import 'package:bookmark_xporter/models/token_set.dart';
import 'package:bookmark_xporter/models/x_account.dart';
import 'package:bookmark_xporter/settings/settings_store.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class ExportService {
  ExportService({
    required this.tokenStore,
    required this.settingsStore,
    required this.oauthClient,
    http.Client? httpClient,
    this.onProgress,
    this.exportDirectory,
  }) : _http = httpClient ?? http.Client();

  final TokenStore tokenStore;
  final SettingsStore settingsStore;
  final OAuthClient oauthClient;
  final http.Client _http;
  final void Function(String message)? onProgress;
  final Future<String> Function()? exportDirectory;

  Future<ExportResult> exportAccount(
    XAccount account, {
    void Function(String message)? onProgress,
  }) async {
    final clientId = await settingsStore.clientId();
    if (clientId == null || clientId.isEmpty) {
      throw XApiException('Add your X Client ID in Settings first.');
    }

    var tokens = await tokenStore.readTokens(account.id);
    if (tokens == null) {
      throw UnauthorizedException();
    }
    if (tokens.isExpired) {
      tokens = await _refresh(account, clientId, tokens.refreshToken);
    }

    try {
      return await _exportWithToken(
        account,
        tokens.accessToken,
        onProgress: onProgress,
      );
    } on UnauthorizedException {
      tokens = await _refresh(account, clientId, tokens.refreshToken);
      return _exportWithToken(
        account,
        tokens.accessToken,
        onProgress: onProgress,
      );
    }
  }

  Future<TokenSet> _refresh(
    XAccount account,
    String clientId,
    String? refreshToken,
  ) async {
    if (refreshToken == null) {
      await tokenStore.markNeedsSignIn(account.id);
      throw UnauthorizedException();
    }
    try {
      final tokens = await oauthClient.refresh(
        clientId: clientId,
        refreshToken: refreshToken,
      );
      await tokenStore.save(account: account, tokens: tokens);
      return tokens;
    } on Exception {
      await tokenStore.markNeedsSignIn(account.id);
      throw UnauthorizedException();
    }
  }

  Future<ExportResult> _exportWithToken(
    XAccount account,
    String accessToken, {
    void Function(String message)? onProgress,
  }) async {
    final api = XApiClient(accessToken: accessToken, httpClient: _http);
    final me = await api.getMe();
    if (me.id != account.id) {
      throw XApiException(
        'Signed-in X account does not match the selected account.',
      );
    }

    final collection = await BookmarkCollector(
      api,
      onProgress: onProgress ?? this.onProgress,
    ).collect(account.id);

    if (!collection.timelinePageSucceeded) {
      throw XApiException('The export stopped before any bookmarks were read.');
    }

    final directory = await _resolveExportDirectory();
    await Directory(directory).create(recursive: true);
    final exportedAt = DateTime.now();
    final files = nextExportFiles(
      directory: directory,
      handle: account.username,
      date: exportedAt,
    );
    await File(files.jsonPath).writeAsString(
      writeBookmarksJson(
        account: account,
        collection: collection,
        exportedAt: exportedAt,
      ),
    );
    await File(files.csvPath)
        .writeAsString(writeBookmarksCsv(collection.posts));
    await File(files.htmlPath).writeAsString(
      writeBookmarksHtml(
        account: account,
        collection: collection,
        exportedAt: exportedAt,
      ),
    );

    return ExportResult(
      accountUsername: account.username,
      directory: directory,
      jsonPath: files.jsonPath,
      csvPath: files.csvPath,
      htmlPath: files.htmlPath,
      postCount: collection.posts.length,
      warnings: collection.warnings,
      partial: collection.partial,
      exportedAt: exportedAt,
    );
  }

  Future<String> _resolveExportDirectory() async {
    if (exportDirectory != null) {
      return exportDirectory!();
    }
    final configured = await settingsStore.exportDirectory();
    if (configured != null && configured.isNotEmpty) {
      return configured;
    }
    final docs = await getApplicationDocumentsDirectory();
    return '${docs.path}/BookmarkXporter';
  }
}
