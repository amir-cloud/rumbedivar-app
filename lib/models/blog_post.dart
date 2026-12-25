/// WordPress blog post DTO per plugin GET /blog, GET /blog/{id}.
class BlogPost {
  final int id;
  final String title;
  final String slug;
  final String excerpt;
  final String content;
  final String date;
  final String image;
  final String author;
  final String link;
  final List<String> categories;

  const BlogPost({
    required this.id,
    this.title = '',
    this.slug = '',
    this.excerpt = '',
    this.content = '',
    this.date = '',
    this.image = '',
    this.author = '',
    this.link = '',
    this.categories = const [],
  });

  factory BlogPost.fromJson(Map<String, dynamic> j) {
    final data = j['data'] is Map<String, dynamic>
        ? j['data'] as Map<String, dynamic>
        : j;
    final p = data['post'] is Map<String, dynamic>
        ? data['post'] as Map<String, dynamic>
        : data;
    List<String> names(dynamic v) {
      if (v is! List) return const [];
      return v
          .map((e) => e is Map ? (e['name'] ?? '').toString() : '$e')
          .where((s) => s.isNotEmpty)
          .toList();
    }

    return BlogPost(
      id: p['id'] is num
          ? (p['id'] as num).toInt()
          : int.tryParse('${p['id'] ?? ''}') ?? 0,
      title: (p['title'] ?? '').toString(),
      slug: (p['slug'] ?? '').toString(),
      excerpt: (p['excerpt'] ??
              p['short_description'] ??
              p['summary'] ??
              '')
          .toString(),
      content: (p['content'] ?? p['body'] ?? '').toString(),
      date: (p['date'] ?? p['date_created'] ?? p['created_at'] ?? '')
          .toString(),
      image: (p['image'] ?? p['image_url'] ?? p['thumbnail'] ?? '').toString(),
      author: (p['author'] is Map
              ? (p['author'] as Map)['name'] ?? ''
              : p['author'] ?? p['author_name'] ?? '')
          .toString(),
      link: (p['link'] ?? p['permalink'] ?? p['url'] ?? '').toString(),
      categories: names(p['categories'] ?? p['category_names']),
    );
  }
}
