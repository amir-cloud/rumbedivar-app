import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/router_support.dart';

import '../config/demo_config.dart';
import '../core/app_error.dart';
import '../core/persian_date.dart';
import '../models/customer.dart';
import '../providers/app_providers.dart';
import '../widgets/price.dart';

/// Order detail: کد/تاریخ سفارش، اطلاعات تحویل‌گیرنده و آدرس، اقلام با
/// امکان ثبت نظر برای هر کالا، جزئیات پرداخت و تاریخچه تراکنش‌ها.
class OrderDetailPage extends ConsumerStatefulWidget {
  const OrderDetailPage({super.key, required this.id});
  final int id;

  @override
  ConsumerState<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends ConsumerState<OrderDetailPage> {
  bool _paying = false;
  String? _payMsg;

  Future<void> _pay(String? method) async {
    setState(() {
      _paying = true;
      _payMsg = null;
    });
    try {
      await ref
          .read(ordersServiceProvider)
          .payOrder(widget.id, paymentMethod: method);
      ref.invalidate(orderDetailProvider(widget.id));
      if (!mounted) return;
      setState(() => _payMsg = 'پرداخت ثبت شد');
    } on AppError catch (e) {
      if (!mounted) return;
      setState(() => _payMsg = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _payMsg = 'پرداخت ناموفق بود');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(orderDetailProvider(widget.id));
    final statuses = ref.watch(orderStatusesProvider);
    final myReviews = ref.watch(myReviewsProvider);
    final boot = ref.watch(bootProvider);
    final currency = boot.maybeWhen(
        data: (b) => b.store.currencySymbol, orElse: () => '');
    final decimals =
        boot.maybeWhen(data: (b) => b.store.numDecimals, orElse: () => 0);
    final labels = statuses.maybeWhen(
        data: (m) => m, orElse: () => const <String, String>{});
    return Scaffold(
      appBar: AppBar(
        title: const Text('جزئیات سفارش'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.popOrGo('/orders'),
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(orderDetailProvider(widget.id));
            await ref.read(orderDetailProvider(widget.id).future);
          },
          child: detail.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (_, _) => ListView(
              children: [
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('خطا در بارگذاری سفارش')),
                ),
                Center(
                  child: ElevatedButton(
                    onPressed: () =>
                        ref.invalidate(orderDetailProvider(widget.id)),
                    child: const Text('تلاش مجدد'),
                  ),
                ),
              ],
            ),
            data: (o) {
              if (o == null) {
                return ListView(
                  children: const [
                    Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('سفارش یافت نشد')),
                    ),
                  ],
                );
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _summaryCard(o, labels, currency, decimals),
                  const SizedBox(height: 12),
                  _recipientCard(o),
                  const SizedBox(height: 12),
                  _shipmentCard(o),
                  const SizedBox(height: 12),
                  _itemsSection(o, myReviews, currency, decimals),
                  const SizedBox(height: 12),
                  _amountsCard(o, currency, decimals),
                  const SizedBox(height: 12),
                  _transactionsCard(o, labels, currency, decimals),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ── کد سفارش / تاریخ سفارش / وضعیت ────────────────────────────────
  Widget _summaryCard(
      OrderDetail o, Map<String, String> labels, String currency, int decimals) {
    final statusLabel = labels[o.status] ?? o.status;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'کد سفارش: ${o.number.isNotEmpty ? o.number : o.id}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                Chip(label: Text(statusLabel)),
              ],
            ),
            const SizedBox(height: 8),
            _infoRow('تاریخ سفارش', formatOrderDate(o.date)),
            if (o.dateModified.isNotEmpty && o.dateModified != o.date)
              _infoRow('آخرین بروزرسانی', formatOrderDate(o.dateModified)),
            _infoRow('وضعیت', statusLabel),
            if (o.paymentMethod.isNotEmpty)
              _infoRow('روش پرداخت', o.paymentMethod),
            if (o.transactionId.isNotEmpty)
              _infoRow('کد پیگیری تراکنش', o.transactionId),
            const SizedBox(height: 4),
            _infoRow(
              'مبلغ کل',
              formatPrice(o.total, currency: currency, decimals: decimals),
              bold: true,
            ),
            if (o.appDiscountApplied)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('تخفیف اپ اعمال شد ✓',
                    style: TextStyle(color: Colors.green)),
              ),
            const SizedBox(height: 12),
            if (o.status == 'pending' ||
                o.status == 'on-hold' ||
                o.status == 'failed')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _paying
                      ? null
                      : () => _pay(o.paymentMethod.isEmpty
                          ? null
                          : o.paymentMethod),
                  child: Text(_paying ? 'در حال پرداخت...' : 'پرداخت سفارش'),
                ),
              ),
            if (_payMsg != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_payMsg!),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('مشاهده فاکتور'),
                onPressed: () => context.push('/orders/${o.id}/invoice'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── تحویل‌گیرنده و آدرس ─────────────────────────────────────────────
  Widget _recipientCard(OrderDetail o) {
    // Recipient = shipping address; fall back to billing when the order
    // carries no shipping block.
    final recipient = o.shipping.isEmpty ? o.billing : o.shipping;
    final showBilling = !o.billing.isEmpty && !o.billing.sameAs(recipient);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('اطلاعات تحویل‌گیرنده',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (recipient.isEmpty)
              const Text('اطلاعات تحویل‌گیرنده برای این سفارش ثبت نشده است')
            else ...[
              if (recipient.fullName.isNotEmpty)
                _infoRow('تحویل‌گیرنده', recipient.fullName),
              if (recipient.phone.isNotEmpty)
                _infoRow('شماره تماس', recipient.phone),
              if (recipient.email.isNotEmpty)
                _infoRow('ایمیل', recipient.email),
              if (recipient.formatted.isNotEmpty)
                _belowRow('آدرس تحویل', recipient.formatted),
            ],
            if (showBilling) ...[
              const SizedBox(height: 12),
              const Text('آدرس صورتحساب',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              if (o.billing.fullName.isNotEmpty)
                _infoRow('نام', o.billing.fullName),
              if (o.billing.phone.isNotEmpty)
                _infoRow('شماره تماس', o.billing.phone),
              if (o.billing.formatted.isNotEmpty)
                _belowRow('آدرس', o.billing.formatted),
            ],
            if (o.customerNote.isNotEmpty) ...[
              const SizedBox(height: 12),
              _infoRow('توضیح سفارش', o.customerNote),
            ],
          ],
        ),
      ),
    );
  }

  // ── مرسوله ──────────────────────────────────────────────────────────
  Widget _shipmentCard(OrderDetail o) {
    final s = o.shipment;
    final statusLabel = _shipmentStatusLabel(s.status);
    final method =
        s.method.isNotEmpty ? s.method : s.carrier;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('مرسوله',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const Spacer(),
                Chip(
                  label: Text(statusLabel,
                      style: const TextStyle(fontSize: 12)),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _shipmentStepper(s.status),
            const SizedBox(height: 8),
            if (method.isNotEmpty) _infoRow('روش ارسال', method),
            if (s.carrier.isNotEmpty && s.carrier != method)
              _infoRow('شرکت حمل‌ونقل', s.carrier),
            if (s.trackingNumber.isNotEmpty) _trackingRow(s.trackingNumber),
            if (s.shippedAt.isNotEmpty)
              _infoRow('تاریخ ارسال', formatOrderDate(s.shippedAt)),
            if (s.deliveryTime.isNotEmpty)
              _infoRow('زمان تحویل انتخابی', s.deliveryTime),
            if (s.estimatedDelivery.isNotEmpty)
              _infoRow('تحویل تخمینی', formatOrderDate(s.estimatedDelivery)),
            if (s.deliveryMethod.isNotEmpty)
              _infoRow('روش تحویل', _deliveryMethodLabel(s.deliveryMethod)),
          ],
        ),
      ),
    );
  }

  String _shipmentStatusLabel(String status) {
    switch (status) {
      case 'awaiting':
        return 'در انتظار ارسال';
      case 'preparing':
        return 'در حال آماده‌سازی';
      case 'shipped':
        return 'ارسال شده';
      case 'delivered':
        return 'تحویل داده شده';
      case 'returned':
        return 'مرجوع شده';
      case 'cancelled':
        return 'لغو شده';
      default:
        return status.isEmpty ? '—' : status;
    }
  }

  String _deliveryMethodLabel(String method) {
    switch (method) {
      case 'locker':
        return 'تحویل در لاکر';
      case 'courier_no_logo':
        return 'پیک بدون لوگو';
      case 'work_address':
        return 'محل کار / آدرس آشنا';
      case 'courier':
        return 'پیک';
      default:
        return method;
    }
  }

  /// ثبت سفارش ← آماده‌سازی ← ارسال ← تحویل.
  /// Cancelled/returned shipments render greyed-out (no progress).
  Widget _shipmentStepper(String status) {
    const labels = ['ثبت سفارش', 'آماده‌سازی', 'ارسال', 'تحویل'];
    final inactive = status == 'cancelled' || status == 'returned';
    final current = switch (status) {
      'awaiting' => 0,
      'preparing' => 1,
      'shipped' => 2,
      'delivered' => 3,
      _ => 0,
    };
    final allDone = status == 'delivered';
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    color: (!inactive && (allDone || i <= current))
                        ? Colors.green
                        : Colors.grey.shade300,
                  ),
                ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: inactive
                      ? Colors.grey.shade200
                      : (allDone || i < current)
                          ? Colors.green
                          : i == current
                              ? Theme.of(context).colorScheme.primary
                              : Colors.white,
                  border: Border.all(
                    color: inactive
                        ? Colors.grey.shade400
                        : (allDone || i <= current)
                            ? Colors.transparent
                            : Colors.grey.shade400,
                  ),
                ),
                alignment: Alignment.center,
                child: (!inactive && (allDone || i < current))
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Icon(
                        i == current && !inactive
                            ? Icons.circle
                            : Icons.circle_outlined,
                        size: i == current && !inactive ? 10 : 16,
                        color: i == current && !inactive
                            ? Colors.white
                            : Colors.grey,
                      ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: inactive
                        ? Colors.grey
                        : (allDone || i <= current)
                            ? Colors.black87
                            : Colors.grey,
                    fontWeight: (allDone || i == current) && !inactive
                        ? FontWeight.w700
                        : FontWeight.normal,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _trackingRow(String tracking) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('کد رهگیری:',
              style: TextStyle(color: Colors.grey.shade700)),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.copy_outlined, size: 18),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            tooltip: 'کپی کد رهگیری',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: tracking));
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('کد رهگیری کپی شد')),
              );
            },
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(tracking,
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  // ── اقلام + ثبت نظر ─────────────────────────────────────────────────
  Widget _itemsSection(OrderDetail o, List<MyReview> myReviews,
      String currency, int decimals) {
    final canReview = o.status == 'completed' ||
        o.status == 'processing' ||
        o.status == 'on-hold';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('اقلام سفارش',
            style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (o.items.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('قلمی در این سفارش ثبت نشده است'),
            ),
          ),
        for (final it in o.items)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // RTL: first child sits at the right edge.
                  _itemThumb(it.image),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('تعداد: ${it.quantity}',
                            style: const TextStyle(color: Colors.grey)),
                        if (it.productId > 0 && canReview) ...[
                          const SizedBox(height: 8),
                          _reviewAction(it, myReviews),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  PriceText(it.total,
                      currency: currency,
                      decimals: decimals,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Product thumbnail for an order line. Icon-only placeholder so it
  /// fits the small slot in demo mode / on error / when the server
  /// sends no image.
  Widget _itemThumb(String url) {
    Widget child;
    if (url.isEmpty) {
      child = _thumbPlaceholder();
    } else if (url.startsWith('assets/')) {
      child = Image.asset(url,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _thumbPlaceholder());
    } else if (kDemoMode) {
      child = _thumbPlaceholder();
    } else {
      child = CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => _thumbPlaceholder(),
      );
    }
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.black12),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(10), child: child),
    );
  }

  Widget _thumbPlaceholder() {
    return Container(
      color: const Color(0xFFF3E4EC),
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined,
          size: 32, color: Color(0xFFC30960)),
    );
  }

  /// Bigger, button-shaped review action with an icon.
  Widget _reviewAction(OrderItem item, List<MyReview> myReviews) {
    final already = myReviews.any((r) => r.productId == item.productId);
    if (already) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline, size: 18, color: Colors.green),
          SizedBox(width: 6),
          Text('نظر شما ثبت شد',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.green)),
        ],
      );
    }
    // FittedBox: keeps the button full-size normally, scales it down
    // instead of overflowing on very narrow item columns.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: SizedBox(
        height: 40,
        child: ElevatedButton.icon(
          icon: const Icon(Icons.rate_review_outlined, size: 20),
          label: const Text('ثبت نظر',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => context.push(
            '/product/${item.productId}/reviews/new',
            extra: item.name,
          ),
        ),
      ),
    );
  }

  // ── جزئیات پرداخت ────────────────────────────────────────────────────
  Widget _amountsCard(OrderDetail o, String currency, int decimals) {
    final hasBreakdown = o.subtotal > 0 ||
        o.shippingTotal > 0 ||
        o.discountTotal > 0 ||
        o.totalTax > 0;
    if (!hasBreakdown) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('جزئیات پرداخت',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (o.subtotal > 0)
              _infoRow('جمع جزء',
                  formatPrice(o.subtotal, currency: currency, decimals: decimals)),
            if (o.shippingTotal > 0)
              _infoRow(
                  'هزینه ارسال',
                  formatPrice(o.shippingTotal,
                      currency: currency, decimals: decimals)),
            if (o.discountTotal > 0)
              _infoRow(
                  'تخفیف',
                  formatPrice(-o.discountTotal,
                      currency: currency, decimals: decimals)),
            if (o.totalTax > 0)
              _infoRow('مالیات',
                  formatPrice(o.totalTax, currency: currency, decimals: decimals)),
            _infoRow(
              'مبلغ قابل پرداخت',
              formatPrice(o.total, currency: currency, decimals: decimals),
              bold: true,
            ),
          ],
        ),
      ),
    );
  }

  // ── تاریخچه تراکنش‌ها ───────────────────────────────────────────────
  Widget _transactionsCard(OrderDetail o, Map<String, String> labels,
      String currency, int decimals) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('تاریخچه تراکنش‌ها',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (o.transactions.isEmpty)
              const Text('تراکنشی برای این سفارش ثبت نشده است')
            else
              for (final tx in o.transactions) ...[
                Row(
                  children: [
                    Icon(
                      _txIcon(tx.type),
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_txLabel(tx, labels),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                          if (formatOrderDate(tx.date).isNotEmpty)
                            Text(formatOrderDate(tx.date),
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.grey)),
                          if (tx.method.isNotEmpty)
                            Text('روش پرداخت: ${tx.method}',
                                style: const TextStyle(fontSize: 12)),
                          if (tx.reference.isNotEmpty)
                            Text('کد پیگیری: ${tx.reference}',
                                style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                    PriceText(tx.amount,
                        currency: currency,
                        decimals: decimals,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }

  String _txLabel(OrderTransaction tx, Map<String, String> labels) {
    switch (tx.type) {
      case 'created':
        return 'ثبت سفارش';
      case 'paid':
      case 'payment':
        return 'پرداخت';
      case 'completed':
        return 'تکمیل سفارش';
      case 'refunded':
      case 'refund':
        return 'بازپرداخت';
      default:
        if (tx.note.isNotEmpty) return tx.note;
        if (tx.status.isNotEmpty) return labels[tx.status] ?? tx.status;
        return 'تراکنش';
    }
  }

  IconData _txIcon(String type) {
    switch (type) {
      case 'created':
        return Icons.receipt_long_outlined;
      case 'paid':
      case 'payment':
        return Icons.payments_outlined;
      case 'completed':
        return Icons.check_circle_outline;
      case 'refunded':
      case 'refund':
        return Icons.keyboard_return_outlined;
      default:
        return Icons.swap_horiz_outlined;
    }
  }

  /// Label pinned to the right (start), value pinned to the left (end).
  /// The value takes all remaining width (Expanded) and aligns to the
  /// end edge — a loose Flexible + Spacer would split the free space
  /// and leave the value floating in the middle.
  Widget _infoRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(
        fontWeight: bold ? FontWeight.w700 : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label:',
              style: style.copyWith(color: Colors.grey.shade700)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.end,
                style: style),
          ),
        ],
      ),
    );
  }

  /// Long values (addresses): label on its own line, value below it,
  /// spanning the full width.
  Widget _belowRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label:',
              style: TextStyle(color: Colors.grey.shade700)),
          const SizedBox(height: 2),
          Text(value),
        ],
      ),
    );
  }
}
