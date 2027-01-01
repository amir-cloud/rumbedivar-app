import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/router_support.dart';
import '../models/store_config.dart';
import '../providers/app_providers.dart';
import '../providers/cart_provider.dart';

/// Profile menu: account info, addresses, reviews & Q&A, orders,
/// and favorites. Details live on their own pages.
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  Future<void> _logout() async {
    await ref.read(authServiceProvider).logout();
    await ref.read(cartProvider.notifier).clear();
    ref.invalidate(customerProvider);
    ref.invalidate(meProvider);
    ref.invalidate(ordersProvider);
    appAuthState.setToken(null);
    if (mounted) context.go('/login');
  }

  Widget _menuTile(
      {required IconData icon,
      required String title,
      required VoidCallback onTap}) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customer = ref.watch(customerProvider);
    final favoritesCfg = ref.watch(bootProvider).maybeWhen(
        data: (b) => b.config.favorites,
        orElse: () => const FavoritesConfig());
    final loyaltyCfg = ref.watch(bootProvider).maybeWhen(
        data: (b) => b.config.loyalty,
        orElse: () => const LoyaltyConfig());
    final favoritesCount = ref.watch(favoritesProvider).length;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: customer.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('خطا در بارگذاری پروفایل'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(customerProvider),
                child: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
        data: (c) {
          if (c == null) return const Center(child: Text('پروفایل یافت نشد'));
          final scheme = Theme.of(context).colorScheme;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('نام کاربری: ${c.username}',
                  style: TextStyle(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 16),
              _menuTile(
                icon: Icons.person_outline,
                title: 'اطلاعات حساب کاربری',
                onTap: () => context.push('/profile/info'),
              ),
              const SizedBox(height: 8),
              _menuTile(
                icon: Icons.location_on_outlined,
                title: 'آدرس‌ها',
                onTap: () => context.push('/profile/addresses'),
              ),
              const SizedBox(height: 8),
              _menuTile(
                icon: Icons.rate_review_outlined,
                title: 'دیدگاه‌ها و پرسش و پاسخ',
                onTap: () => context.push('/profile/reviews-qa'),
              ),
              const SizedBox(height: 8),
              _menuTile(
                icon: Icons.receipt_long,
                title: 'سفارش‌های من',
                onTap: () => context.go('/orders'),
              ),
              if (loyaltyCfg.enabled) ...[
                const SizedBox(height: 8),
                _menuTile(
                  icon: Icons.emoji_events_outlined,
                  title: loyaltyCfg.displayTitle,
                  onTap: () => context.push('/loyalty'),
                ),
              ],
              if (favoritesCfg.enabled) ...[
                const SizedBox(height: 8),
                _menuTile(
                  icon: Icons.favorite_border,
                  title: '${favoritesCfg.displayTitle} ($favoritesCount)',
                  onTap: () => context.push('/favorites'),
                ),
              ],
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: Transform.flip(
                    flipX: true,
                    child: Icon(Icons.logout, color: scheme.error),
                  ),
                  title: Text('خروج', style: TextStyle(color: scheme.error)),
                  onTap: _logout,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
