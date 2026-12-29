import 'package:shared_preferences/shared_preferences.dart';

abstract class SettingsStore {
  Future<String?> clientId();
  Future<void> setClientId(String value);
  Future<String?> exportDirectory();
  Future<void> setExportDirectory(String value);
}

class MemorySettingsStore implements SettingsStore {
  String? _clientId;
  String? _exportDirectory;

  @override
  Future<String?> clientId() async => _clientId;

  @override
  Future<void> setClientId(String value) async {
    _clientId = value.trim();
  }

  @override
  Future<String?> exportDirectory() async => _exportDirectory;

  @override
  Future<void> setExportDirectory(String value) async {
    _exportDirectory = value;
  }
}

class PrefsSettingsStore implements SettingsStore {
  static const _clientIdKey = 'x_client_id';
  static const _exportDirectoryKey = 'export_directory';

  @override
  Future<String?> clientId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_clientIdKey);
  }

  @override
  Future<void> setClientId(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clientIdKey, value.trim());
  }

  @override
  Future<String?> exportDirectory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_exportDirectoryKey);
  }

  @override
  Future<void> setExportDirectory(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_exportDirectoryKey, value);
  }
}
