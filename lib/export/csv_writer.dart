import 'package:bookmark_xporter/models/bookmark_post.dart';

const csvHeader =
    'id,url,created_at,author_username,author_name,text,lang,like_count,reply_count,repost_count,quote_count,bookmark_count,media_urls,folder_names,sources';

String writeBookmarksCsv(List<BookmarkPost> posts) {
  final rows = <String>[csvHeader];
  for (final post in posts) {
    rows.add(
      [
        post.id,
        post.url,
        post.createdAt ?? '',
        post.author?.username ?? '',
        post.author?.name ?? '',
        post.text,
        post.lang ?? '',
        '${post.likeCount ?? ''}',
        '${post.replyCount ?? ''}',
        '${post.repostCount ?? ''}',
        '${post.quoteCount ?? ''}',
        '${post.bookmarkCount ?? ''}',
        post.media
            .map((item) => item.bestUrl ?? '')
            .where((url) => url.isNotEmpty)
            .join(';'),
        post.folders.join(';'),
        post.sources.join(';'),
      ].map(csvEscape).join(','),
    );
  }
  return '${rows.join('\n')}\n';
}

String csvEscape(String value) {
  if (value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}
