import 'package:bookmark_xporter/auth/token_store.dart';
import 'package:bookmark_xporter/models/token_set.dart';
import 'package:bookmark_xporter/models/x_account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saves and lists accounts without losing tokens', () async {
    final store = MemoryTokenStore();
    await store.save(
      account: const XAccount(id: '1', username: 'matt', name: 'Matt'),
      tokens: const TokenSet(
        accessToken: 'a',
        refreshToken: 'r',
        expiresAtEpochMs: 1,
      ),
    );

    expect(await store.listAccounts(), hasLength(1));
    expect((await store.readTokens('1'))!.accessToken, 'a');
  });

  test('removing an account deletes its tokens', () async {
    final store = MemoryTokenStore();
    await store.save(
      account: const XAccount(id: '1', username: 'matt', name: 'Matt'),
      tokens: const TokenSet(
        accessToken: 'a',
        refreshToken: 'r',
        expiresAtEpochMs: 1,
      ),
    );
    await store.delete('1');
    expect(await store.listAccounts(), isEmpty);
    expect(await store.readTokens('1'), isNull);
  });
}
