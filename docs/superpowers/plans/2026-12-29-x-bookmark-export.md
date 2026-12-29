# Bookmark Export Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement the personal Flutter app that signs into X accounts the owner controls and exports bookmarks as JSON, CSV, and HTML on macOS, iOS, Windows, and Linux.

**Architecture:** A public OAuth 2.0 PKCE client talks to `https://api.x.com` with no application server. Tokens live in the platform secure store. Export pages the official bookmarks and folder endpoints, hydrates folder IDs, merges posts, and writes three files. The UI keeps the existing Accounts, Export, Files, and Settings shell.

**Tech Stack:** Flutter 3.50.4, Dart 3.14.4, `http`, `crypto`, `flutter_secure_storage`, `shared_preferences`, `url_launcher`, `path_provider`, `file_picker`, `share_plus`.

## Global Constraints

- Bookmarks are private. Every read uses a user-context OAuth 2.0 token for the signed-in account.
- The official bookmarks list is `GET /2/users/:id/bookmarks`. Folder list is `GET /2/users/:id/bookmarks/folders`. Folder contents is `GET /2/users/:id/bookmarks/folders/:folder_id`.
- Desktop loopback callback: `http://127.0.0.1:17823/callback`
- iOS app callback: `bookmarkexport://callback`
- OAuth scopes: `tweet.read users.read bookmark.read offline.access`
- File names: `{handle}-bookmarks-YYYY-MM-DD.json`, `.csv`, and `.html`. If those names already exist, append `-2`, `-3`, and so on.
- CSV columns: `id,url,created_at,author_username,author_name,text,lang,like_count,reply_count,repost_count,quote_count,bookmark_count,media_urls,folder_names,sources`
- Do not scrape x.com or use browser session cookies.
- Do not log tokens, authorization codes, or PKCE verifiers.
- Platforms: macOS, iOS, Windows, Linux. No Android. No public web app.

---

## File structure

- Create: `lib/models/*.dart` — account, token, post, folder, export result types
- Create: `lib/auth/pkce.dart` — verifier, S256 challenge, state
- Create: `lib/auth/token_store.dart` — secure token persistence
- Create: `lib/auth/oauth_client.dart` — authorize URL, code exchange, refresh
- Create: `lib/auth/loopback_server.dart` — desktop callback listener
- Create: `lib/api/x_api_client.dart` — authenticated X API reads
- Create: `lib/export/*.dart` — pagination, merge, truncation, JSON/CSV/HTML writers, file naming
- Create: `lib/settings/settings_store.dart` — Client ID and export folder
- Modify: `lib/screens/*.dart`, `lib/app.dart`, `lib/main.dart` — real screens
- Modify: `pubspec.yaml`, iOS `Info.plist`, macOS entitlements
- Test: `test/auth/*`, `test/api/*`, `test/export/*`, `test/widget_test.dart`

---

### Task 1: Models and PKCE

**Files:**
- Create: `lib/models/x_account.dart`
- Create: `lib/models/token_set.dart`
- Create: `lib/auth/pkce.dart`
- Test: `test/auth/pkce_test.dart`

**Interfaces:**
- Produces: `PkcePair createPkcePair()`, `String s256Challenge(String verifier)`, `XAccount`, `TokenSet`

- [ ] **Step 1: Write the failing test**

```dart
import 'package:bookmark_xporter/auth/pkce.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('S256 challenge matches RFC 7636 appendix B', () {
    const verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';
    expect(
      s256Challenge(verifier),
      'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
    );
  });

  test('createPkcePair returns unique verifier and state', () {
    final first = createPkcePair();
    final second = createPkcePair();
    expect(first.verifier.length, inInclusiveRange(43, 128));
    expect(first.state, isNot(second.state));
    expect(first.challenge, s256Challenge(first.verifier));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/auth/pkce_test.dart`
Expected: FAIL because `pkce.dart` does not exist

- [ ] **Step 3: Write minimal implementation**

```dart
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

class PkcePair {
  const PkcePair({
    required this.verifier,
    required this.challenge,
    required this.state,
  });
  final String verifier;
  final String challenge;
  final String state;
}

String s256Challenge(String verifier) {
  final digest = sha256.convert(utf8.encode(verifier));
  return base64UrlEncode(digest.bytes).replaceAll('=', '');
}

PkcePair createPkcePair() {
  return PkcePair(
    verifier: _randomUrlSafe(64),
    challenge: s256Challenge(_randomUrlSafe(64)),
    state: _randomUrlSafe(24),
  );
}
```

Fix `createPkcePair` so `challenge` is computed from the same verifier that is returned.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/auth/pkce_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/models lib/auth/pkce.dart test/auth/pkce_test.dart pubspec.yaml pubspec.lock
git commit -m "feat: add PKCE helpers and account models"
```

---

### Task 2: Token store and settings store

**Files:**
- Create: `lib/auth/token_store.dart`
- Create: `lib/settings/settings_store.dart`
- Test: `test/auth/token_store_test.dart`
- Test: `test/settings/settings_store_test.dart`

**Interfaces:**
- Consumes: `XAccount`, `TokenSet`
- Produces: `TokenStore.save/read/delete/listAccounts`, `SettingsStore.clientId/exportDirectory`

- [ ] **Step 1: Write the failing tests**

```dart
test('saves and lists accounts without exposing tokens in the account list', () async {
  final store = MemoryTokenStore();
  await store.save(
    account: const XAccount(id: '1', username: 'matt', name: 'Matt'),
    tokens: const TokenSet(accessToken: 'a', refreshToken: 'r', expiresAtEpochMs: 1),
  );
  expect(await store.listAccounts(), hasLength(1));
  expect((await store.readTokens('1'))!.accessToken, 'a');
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/auth/token_store_test.dart test/settings/settings_store_test.dart`
Expected: FAIL because the stores do not exist

- [ ] **Step 3: Implement memory stores for tests and secure/prefs stores for the app**

`MemoryTokenStore` keeps maps in memory. `SecureTokenStore` writes `account:{id}` JSON and `tokens:{id}` JSON through `FlutterSecureStorage`. `SettingsStore` uses `SharedPreferences` keys `x_client_id` and `export_directory`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/auth/token_store_test.dart test/settings/settings_store_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/auth/token_store.dart lib/settings/settings_store.dart test/auth/token_store_test.dart test/settings/settings_store_test.dart
git commit -m "feat: persist accounts, tokens, and settings"
```

---

### Task 3: OAuth client

**Files:**
- Create: `lib/auth/oauth_client.dart`
- Test: `test/auth/oauth_client_test.dart`

**Interfaces:**
- Consumes: `PkcePair`, Client ID, redirect URI
- Produces: `Uri authorizationUri(...)`, `Future<TokenSet> exchangeCode(...)`, `Future<TokenSet> refresh(...)`

- [ ] **Step 1: Write the failing test**

```dart
test('authorization URI includes PKCE and bookmark scopes', () {
  final uri = authorizationUri(
    clientId: 'abc',
    redirectUri: 'http://127.0.0.1:17823/callback',
    challenge: 'challenge',
    state: 'state',
  );
  expect(uri.host, 'x.com');
  expect(uri.queryParameters['code_challenge_method'], 'S256');
  expect(uri.queryParameters['scope'], 'tweet.read users.read bookmark.read offline.access');
});

test('rejects a callback whose state does not match', () {
  expect(
    () => parseCallback(Uri.parse('http://127.0.0.1:17823/callback?code=c&state=other'), expectedState: 'state'),
    throwsA(isA<OAuthStateException>()),
  );
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/auth/oauth_client_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement authorize URL, callback parse, token exchange, and refresh against a fake HTTP client**

Token POST goes to `https://api.x.com/2/oauth2/token` with `grant_type=authorization_code`, `code`, `redirect_uri`, `code_verifier`, and `client_id`. Refresh uses `grant_type=refresh_token`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/auth/oauth_client_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/auth/oauth_client.dart test/auth/oauth_client_test.dart
git commit -m "feat: add X OAuth PKCE client"
```

---

### Task 4: X API client, pagination, merge, and truncation

**Files:**
- Create: `lib/models/bookmark_post.dart`
- Create: `lib/api/x_api_client.dart`
- Create: `lib/export/bookmark_collector.dart`
- Test: `test/api/x_api_client_test.dart`
- Test: `test/export/bookmark_collector_test.dart`

**Interfaces:**
- Produces: `XApiClient.getMe/getBookmarks/getFolders/getFolderPosts/getPostsByIds`
- Produces: `BookmarkCollector.collect(accountId)` returning posts, folders, warnings

- [ ] **Step 1: Write the failing tests**

```dart
test('pages bookmarks until next_token is absent', () async { /* fake two pages */ });
test('dedupes a post that appears in the main list and a folder', () async { /* merge folders */ });
test('warns when the main list stops at 199 posts', () async { /* truncation */ });
test('warns and continues when a folder request fails', () async { /* folder failure */ });
test('hydrates id-only folder posts and keeps a stub if hydration fails', () async { /* stub row */ });
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/api/x_api_client_test.dart test/export/bookmark_collector_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement the client and collector**

Use the field lists from the spec. Refresh once on 401. Map 402/credits, 403 scope, and 429 using `x-rate-limit-reset`. Retry network failures twice.

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/api/x_api_client_test.dart test/export/bookmark_collector_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/models/bookmark_post.dart lib/api/x_api_client.dart lib/export/bookmark_collector.dart test/api test/export/bookmark_collector_test.dart
git commit -m "feat: collect bookmarks, folders, and truncation warnings"
```

---

### Task 5: JSON, CSV, HTML writers and export service

**Files:**
- Create: `lib/export/file_namer.dart`
- Create: `lib/export/json_writer.dart`
- Create: `lib/export/csv_writer.dart`
- Create: `lib/export/html_writer.dart`
- Create: `lib/export/export_service.dart`
- Test: `test/export/writers_test.dart`
- Test: `test/export/export_service_test.dart`

**Interfaces:**
- Consumes: collector output
- Produces: three files and `ExportResult`

- [ ] **Step 1: Write the failing tests**

```dart
test('CSV escapes quotes and commas', () { /* ... */ });
test('writes json csv and html and suffixes -2 when names exist', () async { /* temp dir */ });
test('empty bookmarks still write three files with no truncation warning', () async { /* ... */ });
test('partial export after a rate-limit stop is labeled partial', () async { /* ... */ });
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/export/writers_test.dart test/export/export_service_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement writers and export service**

HTML is a single offline page with search filtering by text, author, or folder. JSON matches the spec shape.

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/export/writers_test.dart test/export/export_service_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/export test/export
git commit -m "feat: write JSON CSV and HTML bookmark exports"
```

---

### Task 6: Screens, OAuth loopback, and platform config

**Files:**
- Modify: `lib/screens/accounts_screen.dart`
- Modify: `lib/screens/export_screen.dart`
- Modify: `lib/screens/files_screen.dart`
- Modify: `lib/screens/settings_screen.dart`
- Modify: `lib/app.dart`
- Create: `lib/auth/loopback_server.dart`
- Create: `lib/app_scope.dart`
- Modify: `ios/Runner/Info.plist`
- Modify: `macos/Runner/DebugProfile.entitlements`
- Modify: `macos/Runner/Release.entitlements`
- Modify: `test/widget_test.dart`
- Modify: `README.md`

**Interfaces:**
- Consumes: stores, OAuth client, export service
- Produces: working UI for add/remove account, export, files, settings

- [ ] **Step 1: Write the failing widget tests**

```dart
testWidgets('blocks sign-in when Client ID is missing', (tester) async { /* ... */ });
testWidgets('lists a saved account and can remove it', (tester) async { /* ... */ });
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/widget_test.dart`
Expected: FAIL on the new expectations

- [ ] **Step 3: Implement screens and platform callbacks**

Desktop starts the loopback server on port 17823, opens the system browser, and times out after two minutes. iOS registers `bookmarkexport`. macOS entitlements include `com.apple.security.network.client`, `com.apple.security.network.server`, and keychain access.

- [ ] **Step 4: Run the full suite**

Run: `dart format --output none --set-exit-if-changed . && flutter analyze --fatal-infos && flutter test`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib ios macos test README.md pubspec.yaml pubspec.lock
git commit -m "feat: add sign-in export and settings screens"
```

---

## Spec coverage

- Multi-account OAuth, secure tokens, Client ID settings: Tasks 2, 3, 6
- Bookmarks, folders, hydration, merge, truncation: Task 4
- JSON/CSV/HTML, naming, empty and partial exports: Task 5
- Error handling for cancel, missing Client ID, 401/402/403/429, network: Tasks 3, 4, 6
- Platform callbacks and four target OSes: Task 6
