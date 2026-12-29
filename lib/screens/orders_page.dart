import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_error.dart';
import '../core/persian_date.dart';
import '../models/customer.dart';
import '../providers/app_providers.dart';
import '../widgets/price.dart';
import '../widgets/skeleton.dart';

/// Orders list grouped by status tabs at the top:
/// جاری | تحویل داده شده | لغو شده | مرجوع شده (with per-tab counts).
/// Each order lands in exactly one tab via [orderStatusTabFor].
class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key});

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage>
    with SingleTickerProviderStateMixin {
  static const List<String> _tabLabels = [
    'جاری',
    'تحویل داده شده',
    'لغو شده',
    'مرجوع شده',
  ];

  late final TabController _tabs =
      TabController(length: OrderStatusTab.values.length, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(ordersProvider);
    ref.invalidate(orderStatusesProvider);
    await ref.read(ordersProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);
    final statuses = ref.watch(orderStatusesProvider);
    final boot = ref.watch(bootProvider);
    final currency = boot.maybeWhen(
        data: (b) => b.store.currencySymbol, orElse: () => '');
    final decimals =
        boot.maybeWhen(data: (b) => b.store.numDecimals, orElse: () => 0);
    final labels = statuses.maybeWhen(data: (m) => m, orElse: () => const <String, String>{});

    return Directionality(
      textDirection: TextDirection.rtl,
      child: orders.when(
        loading: () => Column(
          children: [
            _tabBar(const {}),
            const Expanded(child: SkeletonList()),
          ],
        ),
        error: (e, _) => Column(
          children: [
            _tabBar(const {}),
            Expanded(
              child: ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Text(
                          e is AppError && e.isDisabled
                              ? 'سفارش‌ها فعلا غیرفعال است'
                              : 'خطا در بارگذاری سفارش‌ها',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => ref.invalidate(ordersProvider),
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        data: (list) {
          final counts = <OrderStatusTab, int>{};
          for (final t in OrderStatusTab.values) {
            counts[t] = list.where((o) => orderStatusTabFor(o.status) == t).length;
          }
          return Column(
            children: [
              _tabBar(counts),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    for (final tab in OrderStatusTab.values)
                      _tabBody(
                        tab,
                        list.where((o) => orderStatusTabFor(o.status) == tab).toList(),
                        labels: labels,
                        currency: currency,
                        decimals: decimals,
                        overallEmpty: list.isEmpty,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tabBar(Map<OrderStatusTab, int> counts) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: TabBar(
        controller: _tabs,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelPadding: const EdgeInsets.symmetric(horizontal: 16),
        tabs: [
          for (var i = 0; i < OrderStatusTab.values.length; i++)
            Tab(
              text: counts.isEmpty
                  ? _tabLabels[i]
                  : '${_tabLabels[i]} (${counts[OrderStatusTab.values[i]] ?? 0})',
            ),
        ],
      ),
    );
  }

  Widget _tabBody(
    OrderStatusTab tab,
    List<OrderSummary> orders, {
    required Map<String, String> labels,
    required String currency,
    required int decimals,
    required bool overallEmpty,
  }) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: orders.isEmpty
          ? ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      overallEmpty && tab == OrderStatusTab.current
                          ? 'هنوز سفارشی ثبت نکرده‌اید'
                          : 'سفارشی در این وضعیت ندارید',
                    ),
                  ),
                ),
                if (overallEmpty && tab == OrderStatusTab.current)
                  Center(
                    child: ElevatedButton(
                      onPressed: () => context.go('/catalog'),
                      child: const Text('رفتن به دسته بندی ها'),
                    ),
                  ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final o = orders[i];
                final label = labels[o.status] ??
                    labels['wc-${o.status}'] ??
                    o.status;
                return Card(
                  child: ListTile(
                    title: Text('کد سفارش: ${o.number}'),
                    subtitle: Text(
                        '$label • ${o.itemCount} قلم • تاریخ سفارش: ${formatOrderDate(o.date)}'),
                    trailing: PriceText(o.total,
                        currency: currency, decimals: decimals),
                    onTap: () => context.push('/orders/${o.id}'),
                  ),
                );
              },
            ),
    );
  }
}
