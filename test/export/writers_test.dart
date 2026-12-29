import 'dart:io';

import 'package:bookmark_xporter/export/bookmark_collector.dart';
import 'package:bookmark_xporter/export/csv_writer.dart';
import 'package:bookmark_xporter/export/file_namer.dart';
import 'package:bookmark_xporter/export/html_writer.dart';
import 'package:bookmark_xporter/export/json_writer.dart';
import 'package:bookmark_xporter/models/bookmark_post.dart';
import 'package:bookmark_xporter/models/x_account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const account = XAccount(id: '1', username: 'matt', name: 'Matt');
  const post = BookmarkPost(
    id: '1',
    url: 'https://x.com/i/status/1',
    text: 'Hello, "world"',
    createdAt: '2026-01-01T00:00:00.000Z',
    lang: 'en',
    author: BookmarkAuthor(id: 'u1', username: 'author', name: 'Author'),
    likeCount: 1,
    folders: ['Read later'],
    sources: ['timeline'],
  );
  final collection = CollectionResult(
    posts: const [post],
    folders: const [BookmarkFolder(id: 'f1', name: 'Read later')],
    warnings: const [],
    partial: false,
    timelinePageSucceeded: true,
  );

  test('CSV escapes quotes and commas', () {
    final csv = writeBookmarksCsv(const [post]);
    expect(csv, contains('"Hello, ""world"""'));
  });

  test('JSON and HTML include the post and stay offline', () {
    final exportedAt = DateTime.utc(2026, 12, 29);
    final json = writeBookmarksJson(
      account: account,
      collection: collection,
      exportedAt: exportedAt,
    );
    final html = writeBookmarksHtml(
      account: account,
      collection: collection,
      exportedAt: exportedAt,
    );
    expect(json, contains('"source": "x-api-v2"'));
    expect(html, contains('Hello, &quot;world&quot;'));
    expect(html.contains('http://'), isFalse);
    expect(html, contains('https://x.com/i/status/1'));
  });

  test('file namer suffixes -2 when names exist', () async {
    final dir = await Directory.systemTemp.createTemp('bx-export');
    addTearDown(() => dir.delete(recursive: true));
    final date = DateTime(2026, 12, 29);
    final first = nextExportFiles(
      directory: dir.path,
      handle: 'matt',
      date: date,
    );
    await File(first.jsonPath).writeAsString('{}');
    final second = nextExportFiles(
      directory: dir.path,
      handle: 'matt',
      date: date,
    );
    expect(second.jsonPath, contains('matt-bookmarks-2026-12-29-2.json'));
  });
}
