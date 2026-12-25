import '../core/api_client.dart';
import '../core/app_error.dart';
import '../models/blog_post.dart';

/// Blog backend: GET /blog (list), GET /blog/{id} (detail).
class BlogService {
  BlogService(this._api);
  final ApiClient _api;

  static List<BlogPost> _parseList(dynamic j) {
    final list = j is List
        ? j
        : (j is Map<String, dynamic> ? (j['data'] ?? j['posts']) : null);
    if (list is List) {
      return list
          .whereType<Map<String, dynamic>>()
          .map(BlogPost.fromJson)
          .where((p) => p.id != 0)
          .toList();
    }
    return const [];
  }

  Future<List<BlogPost>> getPosts(
      {int page = 1, int perPage = 10, String? search}) async {
    try {
      final q = StringBuffer('/blog?page=$page&per_page=$perPage');
      if (search != null && search.trim().isNotEmpty) {
        q.write('&search=${Uri.encodeQueryComponent(search.trim())}');
      }
      return _parseList(await _api.get(q.toString()));
    } on AppError {
      rethrow;
    }
  }

  Future<BlogPost?> getPost(int id) async {
    try {
      final j = await _api.get('/blog/$id');
      if (j is Map<String, dynamic>) return BlogPost.fromJson(j);
      return null;
    } on AppError {
      rethrow;
    }
  }
}
