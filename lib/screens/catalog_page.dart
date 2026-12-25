import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/app_providers.dart';
import '../widgets/demo_image.dart';
import '../widgets/search_hint.dart';

/// Catalog tab: searchable list of categories. Tap a category to view
/// its products. The search field filters the loaded categories by name.
class CatalogPage extends ConsumerStatefulWidget {
  const CatalogPage({super.key});

  @override
  ConsumerState<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends ConsumerState<CatalogPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static String _normalize(String s) => s
      .trim()
      .toLowerCase()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('ة', 'ه');

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider);
    final clearButton = _search.text.isEmpty
        ? null
        : IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _search.clear();
              setState(() {});
            },
          );
    final decoration = InputDecoration(
      prefixIcon: const Icon(Icons.search),
      suffixIcon: clearButton,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      isDense: true,
    );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: decoration.copyWith(
                hint: Builder(
                  builder: (context) => buildSearchHint(context, decoration,
                      highlightBrand: false),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: cats.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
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
                final q = _normalize(_search.text);
                final filtered = q.isEmpty
                    ? list
                    : list
                        .where((c) => _normalize(c.name).contains(q))
                        .toList();
                if (filtered.isEmpty) {
                  return const Center(
                      child: Text('دسته‌بندی‌ای با این نام یافت نشد'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (rowContext, i) {
                    final c = filtered[i];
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
                        trailing: const Icon(Icons.chevron_right),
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
          ),
        ],
      ),
    );
  }
}
