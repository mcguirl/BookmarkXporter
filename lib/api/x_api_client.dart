import 'dart:convert';

import 'package:bookmark_xporter/api/x_api_exception.dart';
import 'package:bookmark_xporter/models/bookmark_post.dart';
import 'package:bookmark_xporter/models/x_account.dart';
import 'package:http/http.dart' as http;

const postFields =
    'created_at,author_id,conversation_id,lang,public_metrics,entities,attachments,note_tweet';
const userFields =
    'created_at,description,public_metrics,verified,username,name,profile_image_url';
const mediaFields = 'type,url,preview_image_url,alt_text,width,height,variants';
const expansions = 'author_id,attachments.media_keys';

class PageResult<T> {
  const PageResult({required this.items, this.nextToken});
  final List<T> items;
  final String? nextToken;
}

class XApiClient {
  XApiClient({
    required this.accessToken,
    http.Client? httpClient,
    this.baseUrl = 'https://api.x.com',
  }) : _http = httpClient ?? http.Client();

  final String accessToken;
  final String baseUrl;
  final http.Client _http;

  Future<XAccount> getMe() async {
    final json = await _get('/2/users/me', {'user.fields': 'username,name'});
    final data = json['data']! as Map<String, Object?>;
    return XAccount(
      id: data['id']! as String,
      username: data['username']! as String,
      name: data['name']! as String,
    );
  }

  Future<PageResult<BookmarkPost>> getBookmarks({
    required String userId,
    String? paginationToken,
    int maxResults = 100,
  }) async {
    final json = await _get('/2/users/$userId/bookmarks', {
      'max_results': '$maxResults',
      'tweet.fields': postFields,
      'user.fields': userFields,
      'media.fields': mediaFields,
      'expansions': expansions,
      'pagination_token': ?paginationToken,
    });
    return PageResult(items: parsePosts(json), nextToken: _nextToken(json));
  }

  Future<PageResult<BookmarkFolder>> getFolders({
    required String userId,
    String? paginationToken,
  }) async {
    final json = await _get('/2/users/$userId/bookmarks/folders', {
      'max_results': '20',
      'pagination_token': ?paginationToken,
    });
    final data = (json['data'] as List<dynamic>? ?? const [])
        .cast<Map<String, Object?>>();
    return PageResult(
      items: [
        for (final folder in data)
          BookmarkFolder(
            id: folder['id']! as String,
            name: folder['name'] as String? ?? folder['id']! as String,
          ),
      ],
      nextToken: _nextToken(json),
    );
  }

  Future<PageResult<BookmarkPost>> getFolderPosts({
    required String userId,
    required String folderId,
    String? paginationToken,
  }) async {
    final json = await _get('/2/users/$userId/bookmarks/folders/$folderId', {
      'max_results': '20',
      'tweet.fields': postFields,
      'user.fields': userFields,
      'media.fields': mediaFields,
      'expansions': expansions,
      'pagination_token': ?paginationToken,
    });
    return PageResult(items: parsePosts(json), nextToken: _nextToken(json));
  }

  Future<List<BookmarkPost>> getPostsByIds(List<String> ids) async {
    if (ids.isEmpty) {
      return const [];
    }
    final json = await _get('/2/tweets', {
      'ids': ids.join(','),
      'tweet.fields': postFields,
      'user.fields': userFields,
      'media.fields': mediaFields,
      'expansions': expansions,
    });
    return parsePosts(json);
  }

  Future<Map<String, Object?>> _get(
    String path,
    Map<String, String> query,
  ) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    late http.Response response;
    try {
      response = await _http.get(
        uri,
        headers: {'Authorization': 'Bearer $accessToken'},
      );
    } on Exception {
      throw XApiException('Network request to X failed.', retryable: true);
    }

    if (response.statusCode == 401) {
      throw UnauthorizedException();
    }
    if (response.statusCode == 402 ||
        (response.statusCode >= 400 &&
            response.body.toLowerCase().contains('credit'))) {
      throw CreditsException();
    }
    if (response.statusCode == 403) {
      throw BookmarkPermissionException();
    }
    if (response.statusCode == 429) {
      throw RateLimitException(
        resetEpochSeconds: int.tryParse(
          response.headers['x-rate-limit-reset'] ?? '',
        ),
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw XApiException(
        'X API request failed with HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
        retryable: response.statusCode >= 500,
      );
    }
    return jsonDecode(response.body) as Map<String, Object?>;
  }
}

String? _nextToken(Map<String, Object?> json) {
  final meta = json['meta'] as Map<String, Object?>?;
  return meta?['next_token'] as String?;
}

List<BookmarkPost> parsePosts(Map<String, Object?> json) {
  final data = (json['data'] as List<dynamic>? ?? const [])
      .cast<Map<String, Object?>>();
  final includes = json['includes'] as Map<String, Object?>? ?? const {};
  final users = {
    for (final user
        in (includes['users'] as List<dynamic>? ?? const [])
            .cast<Map<String, Object?>>())
      user['id']! as String: user,
  };
  final media = {
    for (final item
        in (includes['media'] as List<dynamic>? ?? const [])
            .cast<Map<String, Object?>>())
      item['media_key']! as String: item,
  };

  return [for (final post in data) _parsePost(post, users, media)];
}

BookmarkPost _parsePost(
  Map<String, Object?> post,
  Map<String, Map<String, Object?>> users,
  Map<String, Map<String, Object?>> media,
) {
  final id = post['id']! as String;
  final authorId = post['author_id'] as String?;
  final authorJson = authorId == null ? null : users[authorId];
  final metrics = post['public_metrics'] as Map<String, Object?>? ?? const {};
  final attachments = post['attachments'] as Map<String, Object?>?;
  final mediaKeys = (attachments?['media_keys'] as List<dynamic>? ?? const [])
      .cast<String>();
  final note = post['note_tweet'] as Map<String, Object?>?;

  return BookmarkPost(
    id: id,
    url: 'https://x.com/i/status/$id',
    text: (note?['text'] as String?) ?? (post['text'] as String? ?? ''),
    createdAt: post['created_at'] as String?,
    lang: post['lang'] as String?,
    author: authorJson == null
        ? null
        : BookmarkAuthor(
            id: authorJson['id']! as String,
            username: authorJson['username'] as String? ?? '',
            name: authorJson['name'] as String? ?? '',
          ),
    likeCount: metrics['like_count'] as int?,
    replyCount: metrics['reply_count'] as int?,
    repostCount: metrics['retweet_count'] as int?,
    quoteCount: metrics['quote_count'] as int?,
    bookmarkCount: metrics['bookmark_count'] as int?,
    media: [
      for (final key in mediaKeys)
        if (media[key] != null)
          BookmarkMedia(
            type: media[key]!['type'] as String? ?? 'unknown',
            url: media[key]!['url'] as String?,
            previewImageUrl: media[key]!['preview_image_url'] as String?,
            altText: media[key]!['alt_text'] as String?,
          ),
    ],
  );
}
