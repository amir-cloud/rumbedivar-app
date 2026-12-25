/// In-app notification DTO per plugin GET /notifications.
/// Server scopes rows to the JWT user; [link] is an in-app route
/// ('/orders/123') or an absolute URL, opened on tap.
class AppNotification {
  final int id;
  final String title;
  final String body;
  final String date;
  final bool isRead;
  final String type;
  final String link;

  const AppNotification({
    required this.id,
    this.title = '',
    this.body = '',
    this.date = '',
    this.isRead = false,
    this.type = '',
    this.link = '',
  });

  bool get hasLink => link.trim().isNotEmpty;

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    title: title,
    body: body,
    date: date,
    isRead: isRead ?? this.isRead,
    type: type,
    link: link,
  );

  factory AppNotification.fromJson(Map<String, dynamic> j) {
    bool flag(dynamic v, bool fallback) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) return v == '1' || v.toLowerCase() == 'true';
      return fallback;
    }

    final rawId = j['id'];
    return AppNotification(
      id: rawId is num ? rawId.toInt() : int.tryParse('$rawId') ?? 0,
      title: (j['title'] ?? j['subject'] ?? '').toString(),
      body: (j['body'] ?? j['message'] ?? j['content'] ?? j['text'] ?? '')
          .toString(),
      date: (j['date_created'] ?? j['date'] ?? j['created_at'] ?? '')
          .toString(),
      isRead: flag(j['is_read'] ?? j['read'], false),
      type: (j['type'] ?? j['kind'] ?? '').toString(),
      link: (j['link'] ?? j['url'] ?? j['target'] ?? '').toString(),
    );
  }
}
