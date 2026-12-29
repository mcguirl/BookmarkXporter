class BookmarkMedia {
  const BookmarkMedia({
    required this.type,
    this.url,
    this.previewImageUrl,
    this.altText,
  });

  final String type;
  final String? url;
  final String? previewImageUrl;
  final String? altText;

  String? get bestUrl => url ?? previewImageUrl;

  Map<String, Object?> toJson() => {
    'type': type,
    'url': bestUrl,
    'alt_text': altText ?? '',
  };
}

class BookmarkAuthor {
  const BookmarkAuthor({
    required this.id,
    required this.username,
    required this.name,
  });

  final String id;
  final String username;
  final String name;

  Map<String, Object?> toJson() => {
    'id': id,
    'username': username,
    'name': name,
  };
}

class BookmarkPost {
  const BookmarkPost({
    required this.id,
    required this.url,
    required this.text,
    this.createdAt,
    this.lang,
    this.author,
    this.likeCount,
    this.replyCount,
    this.repostCount,
    this.quoteCount,
    this.bookmarkCount,
    this.media = const [],
    this.folders = const [],
    this.sources = const [],
    this.stub = false,
  });

  final String id;
  final String url;
  final String text;
  final String? createdAt;
  final String? lang;
  final BookmarkAuthor? author;
  final int? likeCount;
  final int? replyCount;
  final int? repostCount;
  final int? quoteCount;
  final int? bookmarkCount;
  final List<BookmarkMedia> media;
  final List<String> folders;
  final List<String> sources;
  final bool stub;

  BookmarkPost copyWith({List<String>? folders, List<String>? sources}) {
    return BookmarkPost(
      id: id,
      url: url,
      text: text,
      createdAt: createdAt,
      lang: lang,
      author: author,
      likeCount: likeCount,
      replyCount: replyCount,
      repostCount: repostCount,
      quoteCount: quoteCount,
      bookmarkCount: bookmarkCount,
      media: media,
      folders: folders ?? this.folders,
      sources: sources ?? this.sources,
      stub: stub,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'url': url,
    'text': text,
    'created_at': createdAt,
    'lang': lang,
    'author': author?.toJson(),
    'public_metrics': {
      'like_count': likeCount,
      'reply_count': replyCount,
      'repost_count': repostCount,
      'quote_count': quoteCount,
      'bookmark_count': bookmarkCount,
    },
    'media': [for (final item in media) item.toJson()],
    'folders': folders,
    'sources': sources,
  };

  factory BookmarkPost.stub(String id) {
    return BookmarkPost(
      id: id,
      url: 'https://x.com/i/status/$id',
      text: '',
      stub: true,
    );
  }
}

class BookmarkFolder {
  const BookmarkFolder({required this.id, required this.name});

  final String id;
  final String name;

  Map<String, Object?> toJson() => {'id': id, 'name': name};
}
