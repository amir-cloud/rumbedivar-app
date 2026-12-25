import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/blog_post.dart';
import '../providers/app_providers.dart';
import '../theme/negarshop_theme.dart';
import 'demo_image.dart';

/// Latest WordPress posts rail shown at the bottom of Home.
/// Hides itself while loading fails or there are no posts.
class BlogSection extends ConsumerWidget {
  const BlogSection({super.key, this.onPostTap});

  final ValueChanged<int>? onPostTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(blogPostsProvider);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: posts.when(
        loading: () => const SizedBox(
          height: 190,
          child: Center(
              child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        error: (_, __) => const SizedBox.shrink(),
        data: (list) {
          if (list.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.article_outlined,
                      size: 20, color: NegarColors.brand),
                  SizedBox(width: 6),
                  Text('وبلاگ',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 190,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => _BlogCard(
                    post: list[i],
                    onTap: onPostTap == null
                        ? null
                        : () => onPostTap!(list[i].id),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BlogCard extends StatelessWidget {
  const _BlogCard({required this.post, this.onTap});
  final BlogPost post;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: NegarColors.cardBorder),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 92,
                width: double.infinity,
                child: DemoImage(
                    url: post.image, borderRadius: 0),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            height: 1.4)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined,
                            size: 13, color: NegarColors.muted),
                        const SizedBox(width: 4),
                        Text(post.date,
                            style: const TextStyle(
                                fontSize: 11, color: NegarColors.muted)),
                      ],
                    ),
                    if (post.excerpt.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(post.excerpt,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11, color: NegarColors.muted)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
