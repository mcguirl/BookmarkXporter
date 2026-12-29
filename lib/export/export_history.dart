import 'dart:convert';

import 'package:bookmark_xporter/models/export_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class ExportHistory {
  Future<List<ExportResult>> list();
  Future<void> add(ExportResult result);
}

class MemoryExportHistory implements ExportHistory {
  final List<ExportResult> _items = [];

  @override
  Future<List<ExportResult>> list() async => List.unmodifiable(_items);

  @override
  Future<void> add(ExportResult result) async {
    _items.insert(0, result);
  }
}

class PrefsExportHistory implements ExportHistory {
  static const _key = 'export_history';

  @override
  Future<List<ExportResult>> list() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    final items = jsonDecode(raw) as List<dynamic>;
    return [
      for (final item in items)
        _fromJson(Map<String, Object?>.from(item as Map)),
    ];
  }

  @override
  Future<void> add(ExportResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final items = await list();
    final next = [result, ...items].take(50).toList();
    await prefs.setString(
      _key,
      jsonEncode([for (final item in next) _toJson(item)]),
    );
  }

  Map<String, Object?> _toJson(ExportResult result) => {
    'accountUsername': result.accountUsername,
    'directory': result.directory,
    'jsonPath': result.jsonPath,
    'csvPath': result.csvPath,
    'htmlPath': result.htmlPath,
    'postCount': result.postCount,
    'warnings': result.warnings,
    'partial': result.partial,
    'exportedAt': result.exportedAt.toIso8601String(),
  };

  ExportResult _fromJson(Map<String, Object?> json) {
    return ExportResult(
      accountUsername: json['accountUsername']! as String,
      directory: json['directory']! as String,
      jsonPath: json['jsonPath']! as String,
      csvPath: json['csvPath']! as String,
      htmlPath: json['htmlPath']! as String,
      postCount: json['postCount']! as int,
      warnings: (json['warnings'] as List<dynamic>? ?? const []).cast<String>(),
      partial: json['partial'] as bool? ?? false,
      exportedAt: DateTime.parse(json['exportedAt']! as String),
    );
  }
}
