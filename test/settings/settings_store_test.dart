import 'package:bookmark_xporter/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stores a trimmed Client ID and export directory', () async {
    final store = MemorySettingsStore();
    await store.setClientId('  abc  ');
    await store.setExportDirectory('/tmp/exports');

    expect(await store.clientId(), 'abc');
    expect(await store.exportDirectory(), '/tmp/exports');
  });
}
