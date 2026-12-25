import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/app_providers.dart';
import '../theme/negarshop_theme.dart';
import '../widgets/demo_image.dart';
import '../widgets/price.dart';

/// Favorite products list (heart toggles on the product page).
/// Stored on-device; details are fetched fresh from the catalog.
class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  Widget _emptyState(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 96),
        const Icon(Icons.favorite_border, size: 64, color: NegarColors.muted),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Text('هنوز محصولی به علاقه‌مندی‌ها اضافه نکرده‌اید',
              textAlign: TextAlign.center),
        ),
        const SizedBox(height: 16),
        Center(
          child: ElevatedButton(
            onPressed: () => context.go('/catalog'),
            child: const Text('رفتن به فروشگاه'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(favoritesProvider);
    final currency = ref.watch(bootProvider).maybeWhen(
        data: (b) => b.store.currencySymbol, orElse: () => 'تومان');
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ids.isEmpty
          ? _emptyState(context)
          : ref.watch(favoriteProductsProvider).when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (_, __) => ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          const Text('خطا در بارگذاری علاقه‌مندی‌ها',
                              textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () =>
                                ref.invalidate(favoriteProductsProvider),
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
                      final p = list[i];
                      return Card(
                        child: InkWell(
                          onTap: () => context.push('/product/${p.id}'),
                          child: Row(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: SizedBox(
                                  width: 72,
                                  height: 72,
                                  child: DemoImage(
                                      url: p.image, borderRadius: 12),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(p.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 4),
                                    RawPriceText(
                                      p.salePrice.isNotEmpty
                                          ? p.salePrice
                                          : p.price,
                                      currency: currency,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'حذف از علاقه‌مندی‌ها',
                                icon: const Icon(Icons.favorite,
                                    color: NegarColors.sale),
                                onPressed: () => ref
                                    .read(favoritesProvider.notifier)
                                    .toggle(p.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
    );
  }
}
