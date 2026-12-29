import 'package:bookmark_xporter/api/x_api_client.dart';
import 'package:bookmark_xporter/api/x_api_exception.dart';
import 'package:bookmark_xporter/models/bookmark_post.dart';

class CollectionResult {
  const CollectionResult({
    required this.posts,
    required this.folders,
    required this.warnings,
    required this.partial,
    required this.timelinePageSucceeded,
  });

  final List<BookmarkPost> posts;
  final List<BookmarkFolder> folders;
  final List<String> warnings;
  final bool partial;
  final bool timelinePageSucceeded;
}

class BookmarkCollector {
  BookmarkCollector(this._client, {this.onProgress});

  final XApiClient _client;
  final void Function(String message)? onProgress;

  Future<CollectionResult> collect(String userId) async {
    final warnings = <String>[];
    final folders = <BookmarkFolder>[];
    final byId = <String, BookmarkPost>{};
    final timelineOrder = <String>[];
    final folderOnly = <String, List<String>>{};
    var partial = false;
    var timelinePageSucceeded = false;
    var timelineCount = 0;

    try {
      String? token;
      do {
        onProgress?.call('Reading bookmarks…');
        final page = await _withRetry(
          () => _client.getBookmarks(userId: userId, paginationToken: token),
        );
        timelinePageSucceeded = true;
        timelineCount += page.items.length;
        for (final post in page.items) {
          timelineOrder.add(post.id);
          byId[post.id] = post.copyWith(sources: const ['timeline']);
        }
        token = page.nextToken;
      } while (token != null);

      if (timelineCount >= 199) {
        warnings.add(
          'The bookmarks list stopped after $timelineCount posts. X may have truncated older bookmarks.',
        );
      }

      try {
        String? folderToken;
        do {
          onProgress?.call('Reading bookmark folders…');
          final page = await _withRetry(
            () => _client.getFolders(
              userId: userId,
              paginationToken: folderToken,
            ),
          );
          folders.addAll(page.items);
          folderToken = page.nextToken;
        } while (folderToken != null);
      } on XApiException catch (error) {
        _rethrowIfFatal(error);
        warnings.add('Could not list bookmark folders: $error');
      }

      for (final folder in folders) {
        try {
          String? folderPostToken;
          var folderCount = 0;
          var lastPageSize = 0;
          var lastHadToken = false;
          do {
            onProgress?.call('Reading folder ${folder.name}…');
            final page = await _withRetry(
              () => _client.getFolderPosts(
                userId: userId,
                folderId: folder.id,
                paginationToken: folderPostToken,
              ),
            );
            lastPageSize = page.items.length;
            lastHadToken = page.nextToken != null;
            folderCount += page.items.length;
            for (final post in page.items) {
              final existing = byId[post.id];
              if (existing == null) {
                byId[post.id] = post.copyWith(
                  folders: [folder.name],
                  sources: const ['folder'],
                );
                folderOnly.putIfAbsent(folder.name, () => []).add(post.id);
              } else {
                byId[post.id] = existing.copyWith(
                  folders: {...existing.folders, folder.name}.toList(),
                  sources: {...existing.sources, 'folder'}.toList(),
                );
              }
            }
            folderPostToken = page.nextToken;
          } while (folderPostToken != null);

          if (!lastHadToken && lastPageSize >= 20) {
            warnings.add(
              'Folder "${folder.name}" returned $folderCount posts and no next page. X may have truncated that folder.',
            );
          }
        } on XApiException catch (error) {
          _rethrowIfFatal(error);
          warnings.add('Could not read folder "${folder.name}": $error');
        }
      }

      await _hydrateMissing(byId, warnings);
    } on RateLimitException {
      if (!timelinePageSucceeded) {
        rethrow;
      }
      partial = true;
      warnings.add(
        'The export stopped because X rate-limited the requests. Posts fetched so far were saved.',
      );
    } on XApiException catch (error) {
      if (!timelinePageSucceeded || _isFatal(error)) {
        rethrow;
      }
      partial = true;
      warnings.add(
        'The export stopped: $error Posts fetched so far were saved.',
      );
    }

    final ordered = <BookmarkPost>[
      for (final id in timelineOrder)
        if (byId[id] != null) byId[id]!,
    ];
    for (final folder in folders) {
      for (final id in folderOnly[folder.name] ?? const <String>[]) {
        if (!timelineOrder.contains(id)) {
          ordered.add(byId[id]!);
        }
      }
    }

    return CollectionResult(
      posts: ordered,
      folders: folders,
      warnings: warnings,
      partial: partial,
      timelinePageSucceeded: timelinePageSucceeded,
    );
  }

  Future<void> _hydrateMissing(
    Map<String, BookmarkPost> byId,
    List<String> warnings,
  ) async {
    final missingIds = [
      for (final post in byId.values)
        if (post.text.isEmpty && post.author == null && !post.stub) post.id,
    ];
    for (var i = 0; i < missingIds.length; i += 100) {
      final batch = missingIds.sublist(
        i,
        i + 100 > missingIds.length ? missingIds.length : i + 100,
      );
      try {
        final hydrated = await _withRetry(() => _client.getPostsByIds(batch));
        final hydratedIds = hydrated.map((post) => post.id).toSet();
        for (final post in hydrated) {
          final existing = byId[post.id]!;
          byId[post.id] = post.copyWith(
            folders: existing.folders,
            sources: existing.sources,
          );
        }
        for (final id in batch.where((id) => !hydratedIds.contains(id))) {
          _stub(byId, warnings, id);
        }
      } on XApiException catch (error) {
        _rethrowIfFatal(error);
        for (final id in batch) {
          _stub(byId, warnings, id);
        }
      }
    }
  }

  void _stub(Map<String, BookmarkPost> byId, List<String> warnings, String id) {
    final existing = byId[id]!;
    byId[id] = BookmarkPost.stub(id)
        .copyWith(folders: existing.folders, sources: existing.sources);
    warnings.add('Could not load full details for bookmarked post $id.');
  }

  bool _isFatal(XApiException error) {
    return error is UnauthorizedException ||
        error is CreditsException ||
        error is BookmarkPermissionException;
  }

  void _rethrowIfFatal(XApiException error) {
    if (_isFatal(error) || error is RateLimitException) {
      throw error;
    }
  }

  Future<T> _withRetry<T>(Future<T> Function() action) async {
    var attempt = 0;
    while (true) {
      try {
        return await action();
      } on RateLimitException catch (error) {
        if (attempt >= 1) {
          rethrow;
        }
        attempt += 1;
        final reset = error.resetEpochSeconds;
        final wait = reset == null
            ? const Duration(seconds: 2)
            : DateTime.fromMillisecondsSinceEpoch(reset * 1000)
                  .difference(DateTime.now());
        await Future<void>.delayed(wait.isNegative ? Duration.zero : wait);
      } on XApiException catch (error) {
        if (!error.retryable || attempt >= 2) {
          rethrow;
        }
        attempt += 1;
        await Future<void>.delayed(Duration(milliseconds: 200 * attempt));
      }
    }
  }
}
