import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/router_support.dart';

import '../providers/app_providers.dart';
import '../theme/negarshop_theme.dart';

/// All reviews for one product, with a shortcut to submit a new one.
class ProductReviewsPage extends ConsumerWidget {
  const ProductReviewsPage(
      {super.key, required this.productId, this.productName = ''});
  final int productId;
  final String productName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(productReviewsProvider(productId));
    final fetchedName = ref.watch(productDetailProvider(productId)).maybeWhen(
        data: (p) => p?.name ?? '', orElse: () => '');
    final name = productName.isNotEmpty ? productName : fetchedName;
    final pageBackground = parseHexColor(ref.watch(bootProvider).maybeWhen(
          data: (b) => b.config.appearance.pageBackgroundColor,
          orElse: () => null,
        )) ??
        NegarColors.pageBg;
    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        title: const Text('دیدگاه‌ها'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.popOrGo('/product/$productId'),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => context
                  .push('/product/$productId/reviews/new', extra: name),
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text('ثبت دیدگاه'),
            ),
          ),
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(productReviewsProvider(productId));
            await ref.read(productReviewsProvider(productId).future);
          },
          child: reviews.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (_, _) => ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      const Text('خطا در بارگذاری دیدگاه‌ها',
                          textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () =>
                            ref.invalidate(productReviewsProvider(productId)),
                        child: const Text('تلاش مجدد'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            data: (list) {
              final ratingSum =
                  list.fold<double>(0, (s, r) => s + r.rating);
              final avg = list.isEmpty ? 0.0 : ratingSum / list.length;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Text(avg.toStringAsFixed(1),
                              style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  for (var i = 1; i <= 5; i++)
                                    Icon(Icons.star,
                                        size: 16,
                                        color: NegarColors.star),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('${list.length} دیدگاه',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: NegarColors.muted)),
                            ],
                          ),
                          const Spacer(),
                          if (name.isNotEmpty)
                            Expanded(
                              child: Text(name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: Text('هنوز نظری ثبت نشده است')),
                    )
                  else
                    for (final r in list)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(r.reviewer.isNotEmpty
                              ? r.reviewer
                              : 'کاربر'),
                          subtitle: Text(r.review),
                          trailing: Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(
                                  text: '★ ',
                                  style:
                                      TextStyle(color: NegarColors.star),
                                ),
                                TextSpan(text: '${r.rating}'),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
