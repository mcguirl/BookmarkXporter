import 'dart:convert';

import 'package:bookmark_xporter/export/bookmark_collector.dart';
import 'package:bookmark_xporter/models/x_account.dart';

String writeBookmarksJson({
  required XAccount account,
  required CollectionResult collection,
  required DateTime exportedAt,
}) {
  return const JsonEncoder.withIndent('  ').convert({
    'exported_at': exportedAt.toIso8601String(),
    'account': {
      'id': account.id,
      'username': account.username,
      'name': account.name,
    },
    'source': 'x-api-v2',
    'warnings': collection.warnings,
    'folders': [for (final folder in collection.folders) folder.toJson()],
    'bookmarks': [for (final post in collection.posts) post.toJson()],
  });
}
