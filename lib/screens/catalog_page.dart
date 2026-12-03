import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/app_providers.dart';
import '../widgets/demo_image.dart';

/// Catalog tab: list of categories. Tap a category to view its products.
class CatalogPage extends ConsumerWidget {
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: cats.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('خطا در بارگذاری دسته‌بندی‌ها'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(categoriesProvider),
                child: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('دسته‌بندی‌ای یافت نشد'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (rowContext, i) {
              final c = list[i];
              final isRtl =
                  Directionality.of(rowContext) == TextDirection.rtl;
              return Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: c.image.isNotEmpty
                      ? SizedBox(
                          width: 56,
                          height: 56,
                          child: DemoImage(url: c.image, borderRadius: 8),
                        )
                      : const Icon(Icons.category_outlined),
                  title: Text(c.name),
                  subtitle: c.count > 0 ? Text('${c.count} محصول') : null,
                  trailing: Icon(Icons.chevron_right),
                  onTap: () => context.push(
                    '/category/${c.id}',
                    extra: c.name,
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
