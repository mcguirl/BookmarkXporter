import 'dart:convert';

import 'package:bookmark_xporter/api/x_api_client.dart';
import 'package:bookmark_xporter/export/bookmark_collector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> postJson(String id, {String text = 'hello'}) => {
  'id': id,
  'text': text,
  'author_id': 'u1',
  'created_at': '2026-01-01T00:00:00.000Z',
  'lang': 'en',
  'public_metrics': {
    'like_count': 1,
    'reply_count': 0,
    'retweet_count': 0,
    'quote_count': 0,
    'bookmark_count': 2,
  },
};

http.Response jsonResponse(Map<String, Object?> body, [int status = 200]) {
  return http.Response(jsonEncode(body), status);
}

void main() {
  test('pages bookmarks until next_token is absent', () async {
    var calls = 0;
    final client = XApiClient(
      accessToken: 'token',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/bookmarks') &&
            !request.url.path.contains('/folders')) {
          calls += 1;
          if (calls == 1) {
            return jsonResponse({
              'data': [postJson('1')],
              'includes': {
                'users': [
                  {'id': 'u1', 'username': 'author', 'name': 'Author'},
                ],
              },
              'meta': {'next_token': 'page2'},
            });
          }
          return jsonResponse({
            'data': [postJson('2')],
            'includes': {
              'users': [
                {'id': 'u1', 'username': 'author', 'name': 'Author'},
              ],
            },
            'meta': {'result_count': 1},
          });
        }
        if (request.url.path.endsWith('/folders')) {
          return jsonResponse({'data': <Object>[]});
        }
        return jsonResponse({'data': <Object>[]});
      }),
    );

    final result = await BookmarkCollector(client).collect('me');
    expect(result.posts.map((post) => post.id), ['1', '2']);
  });

  test('dedupes a post that appears in the main list and a folder', () async {
    final client = XApiClient(
      accessToken: 'token',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/bookmarks') &&
            !request.url.path.contains('folders')) {
          return jsonResponse({
            'data': [postJson('1')],
            'includes': {
              'users': [
                {'id': 'u1', 'username': 'author', 'name': 'Author'},
              ],
            },
          });
        }
        if (request.url.path.endsWith('/folders')) {
          return jsonResponse({
            'data': [
              {'id': 'f1', 'name': 'Read later'},
            ],
          });
        }
        if (request.url.path.contains('/folders/f1')) {
          return jsonResponse({
            'data': [postJson('1')],
            'includes': {
              'users': [
                {'id': 'u1', 'username': 'author', 'name': 'Author'},
              ],
            },
          });
        }
        return jsonResponse({'data': <Object>[]});
      }),
    );

    final result = await BookmarkCollector(client).collect('me');
    expect(result.posts, hasLength(1));
    expect(result.posts.single.folders, ['Read later']);
    expect(result.posts.single.sources, containsAll(['timeline', 'folder']));
  });

  test('warns when the main list stops at 199 posts', () async {
    final client = XApiClient(
      accessToken: 'token',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/bookmarks') &&
            !request.url.path.contains('folders')) {
          return jsonResponse({
            'data': [for (var i = 0; i < 199; i++) postJson('$i')],
            'includes': {
              'users': [
                {'id': 'u1', 'username': 'author', 'name': 'Author'},
              ],
            },
          });
        }
        return jsonResponse({'data': <Object>[]});
      }),
    );

    final result = await BookmarkCollector(client).collect('me');
    expect(result.warnings.join(), contains('truncated'));
  });

  test('warns and continues when a folder request fails', () async {
    final client = XApiClient(
      accessToken: 'token',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/bookmarks') &&
            !request.url.path.contains('folders')) {
          return jsonResponse({
            'data': [postJson('1')],
            'includes': {
              'users': [
                {'id': 'u1', 'username': 'author', 'name': 'Author'},
              ],
            },
          });
        }
        if (request.url.path.endsWith('/folders')) {
          return jsonResponse({
            'data': [
              {'id': 'f1', 'name': 'Broken'},
            ],
          });
        }
        if (request.url.path.contains('/folders/f1')) {
          return http.Response('nope', 500);
        }
        return jsonResponse({'data': <Object>[]});
      }),
    );

    final result = await BookmarkCollector(client).collect('me');
    expect(result.posts, hasLength(1));
    expect(result.warnings.join(), contains('Broken'));
  });

  test('hydrates id-only folder posts', () async {
    final client = XApiClient(
      accessToken: 'token',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/bookmarks') &&
            !request.url.path.contains('folders')) {
          return jsonResponse({'data': <Object>[]});
        }
        if (request.url.path.endsWith('/folders')) {
          return jsonResponse({
            'data': [
              {'id': 'f1', 'name': 'Read later'},
            ],
          });
        }
        if (request.url.path.contains('/folders/f1')) {
          return jsonResponse({
            'data': [
              {'id': '99'},
            ],
          });
        }
        if (request.url.path == '/2/tweets') {
          return jsonResponse({
            'data': [postJson('99', text: 'hydrated')],
            'includes': {
              'users': [
                {'id': 'u1', 'username': 'author', 'name': 'Author'},
              ],
            },
          });
        }
        return jsonResponse({'data': <Object>[]});
      }),
    );

    final result = await BookmarkCollector(client).collect('me');
    expect(result.posts.single.text, 'hydrated');
    expect(result.posts.single.folders, ['Read later']);
  });

  test('keeps a stub if hydration fails', () async {
    final client = XApiClient(
      accessToken: 'token',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/bookmarks') &&
            !request.url.path.contains('folders')) {
          return jsonResponse({'data': <Object>[]});
        }
        if (request.url.path.endsWith('/folders')) {
          return jsonResponse({
            'data': [
              {'id': 'f1', 'name': 'Read later'},
            ],
          });
        }
        if (request.url.path.contains('/folders/f1')) {
          return jsonResponse({
            'data': [
              {'id': '99'},
            ],
          });
        }
        if (request.url.path == '/2/tweets') {
          return jsonResponse({'data': <Object>[]});
        }
        return jsonResponse({'data': <Object>[]});
      }),
    );

    final result = await BookmarkCollector(client).collect('me');
    expect(result.posts.single.stub, isTrue);
    expect(result.posts.single.url, 'https://x.com/i/status/99');
    expect(result.warnings.join(), contains('99'));
  });

  test('warns when a folder page stops at 20 posts', () async {
    final client = XApiClient(
      accessToken: 'token',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/bookmarks') &&
            !request.url.path.contains('folders')) {
          return jsonResponse({'data': <Object>[]});
        }
        if (request.url.path.endsWith('/folders')) {
          return jsonResponse({
            'data': [
              {'id': 'f1', 'name': 'Read later'},
            ],
          });
        }
        if (request.url.path.contains('/folders/f1')) {
          return jsonResponse({
            'data': [for (var i = 0; i < 20; i++) postJson('$i')],
            'includes': {
              'users': [
                {'id': 'u1', 'username': 'author', 'name': 'Author'},
              ],
            },
          });
        }
        return jsonResponse({'data': <Object>[]});
      }),
    );

    final result = await BookmarkCollector(client).collect('me');
    expect(result.warnings.join(), contains('truncated'));
  });

  test('returns a partial result after a rate-limit stop', () async {
    var bookmarkCalls = 0;
    final client = XApiClient(
      accessToken: 'token',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/bookmarks') &&
            !request.url.path.contains('folders')) {
          bookmarkCalls += 1;
          if (bookmarkCalls == 1) {
            return jsonResponse({
              'data': [postJson('1')],
              'includes': {
                'users': [
                  {'id': 'u1', 'username': 'author', 'name': 'Author'},
                ],
              },
              'meta': {'next_token': 'page2'},
            });
          }
          return http.Response(
            'rate limited',
            429,
            headers: {
              'x-rate-limit-reset':
                  '${DateTime.now().millisecondsSinceEpoch ~/ 1000 - 1}',
            },
          );
        }
        return jsonResponse({'data': <Object>[]});
      }),
    );

    final result = await BookmarkCollector(client).collect('me');
    expect(result.partial, isTrue);
    expect(result.posts, hasLength(1));
    expect(result.warnings.join(), contains('rate-limited'));
  });
}
