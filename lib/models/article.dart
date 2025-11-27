class Article {
  final int? id;
  final String url;
  final String? title;
  final String? content;
  final String? sourcePlatform;
  final String? sourceId;
  final String? thumbnailUrl;
  final DateTime? createdAt;
  final bool read;
  final bool favorite;

  Article({
    this.id,
    required this.url,
    this.title,
    this.content,
    this.sourcePlatform,
    this.sourceId,
    this.thumbnailUrl,
    this.createdAt,
    this.read = false,
    this.favorite = false,
  });

  // Convert Article to Map
  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'title': title,
        'content': content,
        'source_platform': sourcePlatform,
        'source_id': sourceId,
        'thumbnail_url': thumbnailUrl,
        'created_at': createdAt?.toIso8601String(),
        'read': read ? 1 : 0,
        'favorite': favorite ? 1 : 0,
      };

  // Create Article from Map
  factory Article.fromJson(Map<String, dynamic> json) => Article(
        id: json['id'],
        url: json['url'],
        title: json['title'],
        content: json['content'],
        sourcePlatform: json['source_platform'],
        sourceId: json['source_id'],
        thumbnailUrl: json['thumbnail_url'],
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'])
            : DateTime.now(),
        read: json['read'] == 1,
        favorite: json['favorite'] == 1,
      );

  // Create a copy of the Article with updated values
  Article copy({
    int? id,
    String? url,
    String? title,
    String? content,
    String? sourcePlatform,
    String? sourceId,
    String? thumbnailUrl,
    DateTime? createdAt,
    bool? read,
    bool? favorite,
  }) =>
      Article(
        id: id ?? this.id,
        url: url ?? this.url,
        title: title ?? this.title,
        content: content ?? this.content,
        sourcePlatform: sourcePlatform ?? this.sourcePlatform,
        sourceId: sourceId ?? this.sourceId,
        thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
        createdAt: createdAt ?? this.createdAt,
        read: read ?? this.read,
        favorite: favorite ?? this.favorite,
      );
}