import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/demo_config.dart';
import '../core/router_support.dart';
import '../providers/app_providers.dart';
import '../providers/cart_provider.dart';
import 'demo_banner.dart';

/// Route-aware AppBar for tab shell — stays fixed outside page transitions.
class ShellAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const ShellAppBar({super.key, this.location});
  final String? location;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    await ref.read(authServiceProvider).logout();
    await ref.read(cartProvider.notifier).clear();
    ref.invalidate(customerProvider);
    ref.invalidate(meProvider);
    ref.invalidate(ordersProvider);
    appAuthState.setToken(null);
    if (context.mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = location ?? GoRouterState.of(context).uri.path;
    if (loc.startsWith('/category/')) {
      final state = GoRouterState.of(context);
      final name = state.extra is String ? state.extra as String : 'محصولات';
      return AppBar(
        leading: IconButton(
          tooltip: 'بازگشت',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/catalog');
            }
          },
        ),
        title: Text(name),
      );
    }
    switch (loc) {
      case '/home':
        return AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.cover,
                    semanticLabel: 'روم به دیوار',
                  ),
                ),
              ),
              if (kDemoMode) ...[
                const SizedBox(width: 8),
                const DemoBanner(),
              ],
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'پروفایل',
              onPressed: () => context.go('/profile'),
              icon: const Icon(Icons.person),
            ),
            IconButton(
              tooltip: 'خروج',
              onPressed: () => _logout(context, ref),
              icon: Transform.flip(flipX: true, child: const Icon(Icons.logout)),
            ),
          ],
        );
      case '/catalog':
        return AppBar(title: const Text('دسته بندی ها'));
      case '/search':
        final extra = GoRouterState.of(context).extra;
        return AppBar(
            title: Text(extra is String ? extra : 'جستجو'));
      case '/cart':
        final cart = ref.watch(cartProvider);
        return AppBar(
          title: const Text('سبد خرید'),
          actions: [
            if (cart.items.isNotEmpty)
              IconButton(
                tooltip: 'پاک کردن سبد',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => ref.read(cartProvider.notifier).clear(),
              ),
          ],
        );
      case '/orders':
        return AppBar(title: const Text('سفارش‌ها'));
      case '/loyalty':
        final loyaltyTitle = ref.watch(bootProvider).maybeWhen(
            data: (b) => b.config.loyalty.displayTitle,
            orElse: () => 'باشگاه مشتریان');
        return AppBar(
          leading: IconButton(
            tooltip: 'بازگشت',
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
          ),
          title: Text(loyaltyTitle),
        );
      case '/notifications':
        final unread = ref.watch(unreadNotificationsProvider);
        return AppBar(
          leading: IconButton(
            tooltip: 'بازگشت',
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
          ),
          title: const Text('پیام‌ها'),
          actions: [
            if (unread > 0)
              Tooltip(
                message: 'خواندن همه',
                // Text first, icon after it (TextButton.icon would put
                // the icon first, i.e. rightmost in RTL).
                child: TextButton(
                  onPressed: () =>
                      ref.read(notificationsProvider.notifier).markAllRead(),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('خواندن همه'),
                      SizedBox(width: 6),
                      Icon(Icons.done_all, size: 20),
                    ],
                  ),
                ),
              ),
          ],
        );
      case '/profile/info':
      case '/profile/addresses':
      case '/profile/reviews-qa':
        return AppBar(
          leading: IconButton(
            tooltip: 'بازگشت',
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/profile');
              }
            },
          ),
          title: Text(loc == '/profile/info'
              ? 'اطلاعات حساب کاربری'
              : loc == '/profile/addresses'
                  ? 'آدرس‌ها'
                  : 'دیدگاه‌ها و پرسش و پاسخ'),
        );
      case '/favorites':
        final favTitle = ref.watch(bootProvider).maybeWhen(
            data: (b) => b.config.favorites.displayTitle,
            orElse: () => 'محصولات مورد علاقه');
        return AppBar(
          leading: IconButton(
            tooltip: 'بازگشت',
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/profile');
              }
            },
          ),
          title: Text(favTitle),
        );
      case '/profile':
        return AppBar(
          title: const Text('پروفایل'),
          actions: [
            IconButton(
              tooltip: 'خروج',
              icon: Transform.flip(flipX: true, child: const Icon(Icons.logout)),
              onPressed: () => _logout(context, ref),
            ),
          ],
        );
      default:
        return AppBar();
    }
  }
}
