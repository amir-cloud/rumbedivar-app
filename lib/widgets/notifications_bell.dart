import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/app_providers.dart';

/// Bell button shown beside the Home search box, ringed by a circular
/// border in the search box's color ([borderColor]). Badge shows the
/// unread count; tapping opens the notifications page.
class NotificationsBell extends ConsumerWidget {
  const NotificationsBell({super.key, this.borderColor});
  final Color? borderColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider);
    final color =
        borderColor ?? Theme.of(context).colorScheme.outlineVariant;
    final button = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
      child: IconButton(
        tooltip: 'پیام‌ها',
        onPressed: () => context.push('/notifications'),
        icon: Icon(
          unread > 0 ? Icons.notifications : Icons.notifications_none_outlined,
        ),
      ),
    );
    if (unread <= 0) return button;
    return Badge(label: Text(unread > 99 ? '99+' : '$unread'), child: button);
  }
}
