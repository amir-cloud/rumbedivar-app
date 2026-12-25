import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/app_providers.dart';
import '../theme/negarshop_theme.dart';

/// My reviews (recorded on-device when posting from a product page)
/// and Q&A guidance, in two top tabs.
class ReviewsQaPage extends ConsumerWidget {
  const ReviewsQaPage({super.key});

  Widget _reviewsTab(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(myReviewsProvider);
    if (reviews.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.rate_review_outlined,
                      size: 40, color: NegarColors.muted),
                  const SizedBox(height: 8),
                  const Text('هنوز دیدگاهی ثبت نکرده‌اید',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.go('/catalog'),
                    child: const Text('رفتن به فروشگاه'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: reviews.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final r = reviews[i];
        return Card(
          child: InkWell(
            onTap: () => context.push('/product/${r.productId}'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(r.productName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                      ),
                      for (var s = 1; s <= 5; s++)
                        Icon(Icons.star,
                            size: 15,
                            color: s <= r.rating
                                ? NegarColors.star
                                : NegarColors.cardBorder),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(r.content,
                      style: const TextStyle(fontSize: 13, height: 1.6)),
                  const SizedBox(height: 6),
                  Text(r.date,
                      style: const TextStyle(
                          fontSize: 11, color: NegarColors.muted)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _qaTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.help_outline,
                    size: 40, color: NegarColors.muted),
                const SizedBox(height: 8),
                const Text(
                  'برای ثبت پرسش، به صفحه هر محصول بروید و در بخش «پرسش و پاسخ» سؤال خود را بپرسید؛ پاسخ‌ها همان‌جا زیر هر محصول نمایش داده می‌شوند.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.7),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => context.go('/catalog'),
                  icon: const Icon(Icons.help_outline),
                  label: const Text('رفتن به فروشگاه'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(
              tabs: [
                Tab(text: 'دیدگاه‌ها'),
                Tab(text: 'پرسش و پاسخ'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _reviewsTab(context, ref),
                  _qaTab(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
