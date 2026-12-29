import 'dart:convert';

import 'package:bookmark_xporter/models/token_set.dart';
import 'package:bookmark_xporter/models/x_account.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class TokenStore {
  Future<List<XAccount>> listAccounts();
  Future<void> save({required XAccount account, required TokenSet tokens});
  Future<TokenSet?> readTokens(String accountId);
  Future<void> markNeedsSignIn(String accountId);
  Future<void> delete(String accountId);
}

class MemoryTokenStore implements TokenStore {
  final Map<String, XAccount> _accounts = {};
  final Map<String, TokenSet> _tokens = {};

  @override
  Future<List<XAccount>> listAccounts() async => _accounts.values.toList();

  @override
  Future<void> save({
    required XAccount account,
    required TokenSet tokens,
  }) async {
    _accounts[account.id] = account.copyWith(needsSignIn: false);
    _tokens[account.id] = tokens;
  }

  @override
  Future<TokenSet?> readTokens(String accountId) async => _tokens[accountId];

  @override
  Future<void> markNeedsSignIn(String accountId) async {
    final account = _accounts[accountId];
    if (account != null) {
      _accounts[accountId] = account.copyWith(needsSignIn: true);
    }
    _tokens.remove(accountId);
  }

  @override
  Future<void> delete(String accountId) async {
    _accounts.remove(accountId);
    _tokens.remove(accountId);
  }
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _indexKey = 'account_index';
  final FlutterSecureStorage _storage;

  @override
  Future<List<XAccount>> listAccounts() async {
    final ids = await _ids();
    final accounts = <XAccount>[];
    for (final id in ids) {
      final raw = await _storage.read(key: 'account:$id');
      if (raw != null) {
        accounts.add(
          XAccount.fromJson(jsonDecode(raw) as Map<String, Object?>),
        );
      }
    }
    return accounts;
  }

  @override
  Future<void> save({
    required XAccount account,
    required TokenSet tokens,
  }) async {
    final ids = await _ids();
    if (!ids.contains(account.id)) {
      ids.add(account.id);
      await _storage.write(key: _indexKey, value: jsonEncode(ids));
    }
    await _storage.write(
      key: 'account:${account.id}',
      value: jsonEncode(account.copyWith(needsSignIn: false).toJson()),
    );
    await _storage.write(
      key: 'tokens:${account.id}',
      value: jsonEncode(tokens.toJson()),
    );
  }

  @override
  Future<TokenSet?> readTokens(String accountId) async {
    final raw = await _storage.read(key: 'tokens:$accountId');
    if (raw == null) {
      return null;
    }
    return TokenSet.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }

  @override
  Future<void> markNeedsSignIn(String accountId) async {
    final raw = await _storage.read(key: 'account:$accountId');
    if (raw != null) {
      final account = XAccount.fromJson(
        jsonDecode(raw) as Map<String, Object?>,
      );
      await _storage.write(
        key: 'account:$accountId',
        value: jsonEncode(account.copyWith(needsSignIn: true).toJson()),
      );
    }
    await _storage.delete(key: 'tokens:$accountId');
  }

  @override
  Future<void> delete(String accountId) async {
    final ids = await _ids()
      ..remove(accountId);
    await _storage.write(key: _indexKey, value: jsonEncode(ids));
    await _storage.delete(key: 'account:$accountId');
    await _storage.delete(key: 'tokens:$accountId');
  }

  Future<List<String>> _ids() async {
    final raw = await _storage.read(key: _indexKey);
    if (raw == null || raw.isEmpty) {
      return <String>[];
    }
    return (jsonDecode(raw) as List<dynamic>).cast<String>();
  }
}
