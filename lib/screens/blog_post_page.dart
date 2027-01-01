import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/router_support.dart';

import '../providers/app_providers.dart';
import '../theme/negarshop_theme.dart';
import '../widgets/demo_image.dart';

/// Single WordPress blog post (opened from the Home blog rail).
class BlogPostPage extends ConsumerWidget {
  const BlogPostPage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = ref.watch(blogPostProvider(id));
    final pageBackground = parseHexColor(ref.watch(bootProvider).maybeWhen(
          data: (b) => b.config.appearance.pageBackgroundColor,
          orElse: () => null,
        )) ??
        NegarColors.pageBg;
    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        title: const Text('وبلاگ'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.popOrGo('/home'),
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(blogPostProvider(id));
            await ref.read(blogPostProvider(id).future);
          },
          child: post.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (_, _) => ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      const Text('خطا در بارگذاری نوشته',
                          textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () =>
                            ref.invalidate(blogPostProvider(id)),
                        child: const Text('تلاش مجدد'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            data: (p) {
              if (p == null) {
                return ListView(
                  children: const [
                    Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('نوشته یافت نشد')),
                    ),
                  ],
                );
              }
              final body = negarStripHtml(
                  p.content.isNotEmpty ? p.content : p.excerpt);
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (p.image.isNotEmpty) ...[
                    SizedBox(
                      height: 210,
                      width: double.infinity,
                      child: DemoImage(url: p.image, borderRadius: 12),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(p.title,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          height: 1.5)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.person_outline,
                          size: 16, color: NegarColors.muted),
                      const SizedBox(width: 4),
                      Text(p.author,
                          style: const TextStyle(
                              fontSize: 12.5, color: NegarColors.muted)),
                      const SizedBox(width: 16),
                      const Icon(Icons.calendar_today_outlined,
                          size: 15, color: NegarColors.muted),
                      const SizedBox(width: 4),
                      Text(p.date,
                          style: const TextStyle(
                              fontSize: 12.5, color: NegarColors.muted)),
                    ],
                  ),
                  if (p.categories.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: p.categories
                          .map((c) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: NegarColors.chipBg,
                                  borderRadius:
                                      BorderRadius.circular(999),
                                ),
                                child: Text(c,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: NegarColors.dark)),
                              ))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (body.isNotEmpty)
                    Text(body,
                        style: const TextStyle(
                            fontSize: 14, height: 1.9)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
