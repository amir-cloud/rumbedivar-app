import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/landing.dart';
import '../models/notification.dart';
import '../providers/app_providers.dart';
import '../widgets/home_slider.dart';
import '../widgets/skeleton.dart';

/// In-app notifications list, opened from the Home bell icon.
/// The AppBar «خواندن همه» action (or tapping a row) marks items as
/// read, which clears the Home bell badge.
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  Future<void> _openNotification(
    BuildContext context,
    WidgetRef ref,
    AppNotification n,
  ) async {
    await ref.read(notificationsProvider.notifier).markRead(n.id);
    if (!context.mounted || !n.hasLink) return;
    final target = resolveSlideLink(HomeSlide(url: n.link));
    switch (target.kind) {
      case SlideLinkKind.none:
        return;
      case SlideLinkKind.internal:
        context.push(target.value);
        return;
      case SlideLinkKind.external:
        final uri = Uri.tryParse(target.value);
        if (uri == null) return;
        var opened = false;
        try {
          opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (_) {
          opened = false;
        }
        if (!context.mounted || opened) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'لینک قابل باز شدن نیست',
              textDirection: TextDirection.rtl,
            ),
          ),
        );
    }
  }

  /// Shown when the server returns no notifications at all.
  Widget _emptyState(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.22),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.outlineVariant, width: 1.5),
                ),
                child: Icon(
                  Icons.notifications_none_outlined,
                  size: 48,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'هنوز پیامی نیومده',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'جدیدترین پیشنهاد ها ، تخفیف ها و وضعیت سفارشات را اینجا نمایش می دهیم.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.go('/catalog'),
                child: const Text('مشاهده فروشگاه'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: RefreshIndicator(
        onRefresh: () => ref.read(notificationsProvider.notifier).refresh(),
        child: notifications.when(
          loading: () => const SkeletonList(),
          error: (_, __) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    const Text(
                      'خطا در بارگذاری پیام‌ها',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () =>
                          ref.read(notificationsProvider.notifier).refresh(),
                      child: const Text('تلاش مجدد'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          data: (list) {
            if (list.isEmpty) return _emptyState(context);
            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final n = list[i];
                return Card(
                  child: ListTile(
                    leading: Icon(
                      n.isRead
                          ? Icons.notifications_none_outlined
                          : Icons.notifications,
                      color: n.isRead
                          ? null
                          : Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(
                      n.title,
                      style: TextStyle(
                        fontWeight: n.isRead
                            ? FontWeight.normal
                            : FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      [
                        if (n.body.isNotEmpty) n.body,
                        if (n.date.isNotEmpty) n.date,
                      ].join(' • '),
                    ),
                    // chevron_right auto-flips in RTL to point left
                    // (forward); chevron_left would flip to point right.
                    trailing:
                        n.hasLink ? const Icon(Icons.chevron_right) : null,
                    onTap: () => _openNotification(context, ref, n),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
