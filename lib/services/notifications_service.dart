import '../core/api_client.dart';
import '../core/app_error.dart';
import '../models/notification.dart';

/// Notifications backend: GET /notifications, POST /notifications/{id}/read,
/// POST /notifications/read-all. All calls JWT-scoped server-side.
class NotificationsService {
  NotificationsService(this._api);
  final ApiClient _api;

  static List<AppNotification> _parseList(dynamic j) {
    final list = j is List
        ? j
        : (j is Map<String, dynamic>
              ? (j['data'] ?? j['notifications'])
              : null);
    if (list is List) {
      return list
          .whereType<Map<String, dynamic>>()
          .map(AppNotification.fromJson)
          .where((n) => n.id != 0)
          .toList();
    }
    return const [];
  }

  Future<List<AppNotification>> getNotifications() async {
    try {
      return _parseList(await _api.get('/notifications'));
    } on AppError {
      rethrow;
    }
  }

  /// Best-effort: older servers may not expose the read endpoints yet;
  /// the notifier still updates local state so the badge clears.
  Future<void> markRead(int id) async {
    try {
      await _api.post('/notifications/$id/read', {});
    } on AppError {
      rethrow;
    }
  }

  Future<void> markAllRead() async {
    try {
      await _api.post('/notifications/read-all', {});
    } on AppError {
      rethrow;
    }
  }
}
