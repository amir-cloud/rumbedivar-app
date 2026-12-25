import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_error.dart';
import '../core/router_support.dart';
import '../models/store_config.dart';
import '../providers/app_providers.dart';
import '../providers/cart_provider.dart';

/// Profile menu: account info, addresses, reviews & Q&A, orders,
/// favorites, and account deletion. Details live on their own pages.
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  bool _saving = false;
  String? _msg;

  Future<void> _deleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف حساب', textDirection: TextDirection.rtl),
        content: const Text(
          'حساب و داده‌های شما حذف می‌شوند. ادامه می‌دهید؟',
          textDirection: TextDirection.rtl,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('انصراف')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(authServiceProvider).deleteAccount();
    } on AppError catch (e) {
      if (!mounted) return;
      setState(() {
        _msg = e.message;
        _saving = false;
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _msg = 'حذف حساب ناموفق بود';
        _saving = false;
      });
      return;
    }
    await ref.read(cartProvider.notifier).clear();
    appAuthState.setToken(null);
    ref.invalidate(customerProvider);
    ref.invalidate(meProvider);
    ref.invalidate(ordersProvider);
    if (!mounted) return;
    context.go('/login');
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
    final favoritesCount = ref.watch(favoritesProvider).length;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: customer.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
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
              if (_msg != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_msg!,
                      style: TextStyle(
                          color: scheme.error,
                          fontWeight: FontWeight.w500)),
                ),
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
              if (favoritesCfg.enabled) ...[
                const SizedBox(height: 8),
                _menuTile(
                  icon: Icons.favorite_border,
                  title: '${favoritesCfg.displayTitle} ($favoritesCount)',
                  onTap: () => context.push('/favorites'),
                ),
              ],
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: _saving ? null : _deleteAccount,
                icon: Icon(Icons.delete_forever, color: scheme.error),
                label: Text('حذف حساب و داده‌ها',
                    style: TextStyle(color: scheme.error)),
              ),
            ],
          );
        },
      ),
    );
  }
}
