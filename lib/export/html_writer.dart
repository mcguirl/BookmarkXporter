import 'package:bookmark_xporter/export/bookmark_collector.dart';
import 'package:bookmark_xporter/models/bookmark_post.dart';
import 'package:bookmark_xporter/models/x_account.dart';

String writeBookmarksHtml({
  required XAccount account,
  required CollectionResult collection,
  required DateTime exportedAt,
}) {
  final warnings = collection.warnings
      .map((warning) => '<li>${htmlEscape(warning)}</li>')
      .join();
  final articles = collection.posts.map(_article).join('\n');
  return '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>@${htmlEscape(account.username)} bookmarks</title>
  <style>
    body { font-family: sans-serif; margin: 24px; }
    article { border-bottom: 1px solid #ddd; padding: 12px 0; }
    .warnings { background: #fff4d6; padding: 12px; }
  </style>
</head>
<body>
  <h1>@${htmlEscape(account.username)} bookmarks</h1>
  <p>Exported ${htmlEscape(exportedAt.toIso8601String())}</p>
  ${collection.warnings.isEmpty ? '' : '<div class="warnings"><strong>Warnings</strong><ul>$warnings</ul></div>'}
  <p><input id="q" type="search" placeholder="Search text, author, or folder"></p>
  <div id="posts">
  $articles
  </div>
  <script>
    const input = document.getElementById('q');
    input.addEventListener('input', () => {
      const q = input.value.toLowerCase();
      for (const article of document.querySelectorAll('article')) {
        article.style.display = article.dataset.search.includes(q) ? '' : 'none';
      }
    });
  </script>
</body>
</html>
''';
}

String _article(BookmarkPost post) {
  final author = post.author == null
      ? ''
      : '${post.author!.name} (@${post.author!.username})';
  final media = post.media
      .map((item) => item.bestUrl)
      .whereType<String>()
      .map(
        (url) => '<li><a href="${htmlEscape(url)}">${htmlEscape(url)}</a></li>',
      )
      .join();
  final search = [
    post.text,
    author,
    post.folders.join(' '),
  ].join(' ').toLowerCase();
  return '''
<article data-search="${htmlEscape(search)}">
  <p><strong>${htmlEscape(author)}</strong> ${htmlEscape(post.createdAt ?? '')}</p>
  <p>${htmlEscape(post.text)}</p>
  <p>Folders: ${htmlEscape(post.folders.join(', '))}</p>
  <p><a href="${htmlEscape(post.url)}">${htmlEscape(post.url)}</a></p>
  ${media.isEmpty ? '' : '<ul>$media</ul>'}
</article>
''';
}

String htmlEscape(String value) {
  return value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
