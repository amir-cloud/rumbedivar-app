import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../core/persian_date.dart';
import '../models/customer.dart';
import '../providers/app_providers.dart';
import '../services/invoice_pdf_service.dart';
import '../widgets/price.dart';

/// Printable-style invoice for an order: seller/buyer header, line items,
/// amount breakdown and payment reference, downloadable as PDF. Data
/// comes from the same GET /orders/{id} payload as the order detail.
class OrderInvoicePage extends ConsumerStatefulWidget {
  const OrderInvoicePage({super.key, required this.id});
  final int id;

  @override
  ConsumerState<OrderInvoicePage> createState() => _OrderInvoicePageState();
}

class _OrderInvoicePageState extends ConsumerState<OrderInvoicePage> {
  bool _downloading = false;

  @override
  Widget build(BuildContext context) {
    final id = widget.id;
    final detail = ref.watch(orderDetailProvider(id));
    final statuses = ref.watch(orderStatusesProvider);
    final boot = ref.watch(bootProvider);
    final currency = boot.maybeWhen(
        data: (b) => b.store.currencySymbol, orElse: () => '');
    final decimals =
        boot.maybeWhen(data: (b) => b.store.numDecimals, orElse: () => 0);
    final storeName = boot.maybeWhen(
        data: (b) => b.store.name, orElse: () => '');
    final storeUrl =
        boot.maybeWhen(data: (b) => b.store.url, orElse: () => '');
    final labels = statuses.maybeWhen(
        data: (m) => m, orElse: () => const <String, String>{});

    return Scaffold(
      appBar: AppBar(
        title: const Text('فاکتور سفارش'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/orders/$id');
            }
          },
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => ListView(
            children: [
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('خطا در بارگذاری فاکتور')),
              ),
              Center(
                child: ElevatedButton(
                  onPressed: () => ref.invalidate(orderDetailProvider(id)),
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
            final statusLabel = labels[o.status] ?? o.status;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _invoiceCard(
                  context,
                  o,
                  storeName: storeName,
                  storeUrl: storeUrl,
                  statusLabel: statusLabel,
                  currency: currency,
                  decimals: decimals,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    icon: _downloading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_outlined),
                    label: Text(_downloading
                        ? 'در حال ساخت PDF…'
                        : 'دانلود PDF'),
                    onPressed: _downloading
                        ? null
                        : () => _downloadPdf(
                              o,
                              storeName: storeName,
                              storeUrl: storeUrl,
                              statusLabel: statusLabel,
                              currency: currency,
                              decimals: decimals,
                            ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Builds the invoice PDF, saves it to the device storage and opens
  /// it; the snackbar keeps a retry-open action when no viewer matched.
  Future<void> _downloadPdf(
    OrderDetail o, {
    required String storeName,
    required String storeUrl,
    required String statusLabel,
    required String currency,
    required int decimals,
  }) async {
    setState(() => _downloading = true);
    try {
      final bytes = await const InvoicePdfService().build(
        o,
        storeName: storeName,
        storeUrl: storeUrl,
        statusLabel: statusLabel,
        currency: currency,
        decimals: decimals,
      );
      final dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
      final number = o.number.isNotEmpty ? o.number : '${o.id}';
      final file = File('${dir.path}/invoice-$number.pdf');
      await file.writeAsBytes(bytes, flush: true);
      final result = await OpenFilex.open(file.path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.type == ResultType.done
              ? 'فاکتور PDF دانلود شد'
              : 'فایل PDF ذخیره شد: ${file.path}'),
          action: result.type == ResultType.done
              ? null
              : SnackBarAction(
                  label: 'باز کردن',
                  onPressed: () => OpenFilex.open(file.path),
                ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('دانلود فاکتور ناموفق بود')),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Widget _invoiceCard(
    BuildContext context,
    OrderDetail o, {
    required String storeName,
    required String storeUrl,
    required String statusLabel,
    required String currency,
    required int decimals,
  }) {
    final buyer = o.billing.isEmpty ? o.shipping : o.billing;
    final delivery = o.shipping.isEmpty ? o.billing : o.shipping;
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header: seller + invoice title ──
            Center(
              child: Column(
                children: [
                  Text(
                    storeName.isEmpty ? 'فروشگاه' : storeName,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text('فاکتور فروش',
                      style: TextStyle(fontSize: 15, color: Colors.grey)),
                  if (storeUrl.isNotEmpty)
                    Text(storeUrl,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Divider(),
            _row('کد سفارش', o.number.isNotEmpty ? o.number : '${o.id}'),
            _row('تاریخ سفارش', formatOrderDate(o.date)),
            _row('وضعیت سفارش', statusLabel),
            if (o.datePaid.isNotEmpty)
              _row('تاریخ پرداخت', formatOrderDate(o.datePaid)),
            const Divider(),

            // ── Buyer / delivery ──
            const Text('اطلاعات خریدار و تحویل',
                style:
                    TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (!buyer.isEmpty) ...[
              if (buyer.fullName.isNotEmpty)
                _row('خریدار', buyer.fullName),
              if (buyer.phone.isNotEmpty) _row('تلفن', buyer.phone),
              if (buyer.email.isNotEmpty) _row('ایمیل', buyer.email),
            ],
            if (!delivery.isEmpty && delivery.formatted.isNotEmpty)
              _belowRow('نشانی تحویل', delivery.formatted),
            if (buyer.isEmpty && delivery.isEmpty)
              const Text('اطلاعات خریدار ثبت نشده است'),
            const Divider(),

            // ── Items ──
            const Row(
              children: [
                Expanded(
                    flex: 4,
                    child: Text('کالا',
                        style: TextStyle(fontWeight: FontWeight.w700))),
                Expanded(
                    flex: 1,
                    child: Text('تعداد',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w700))),
                Expanded(
                    flex: 2,
                    child: Text('مبلغ',
                        textAlign: TextAlign.end,
                        style: TextStyle(fontWeight: FontWeight.w700))),
              ],
            ),
            const SizedBox(height: 8),
            if (o.items.isEmpty)
              const Text('قلمی در این سفارش ثبت نشده است'),
            for (var i = 0; i < o.items.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 4, child: Text('${i + 1}. ${o.items[i].name}')),
                  Expanded(
                      flex: 1,
                      child: Text('${o.items[i].quantity}',
                          textAlign: TextAlign.center)),
                  Expanded(
                      flex: 2,
                      child: PriceText(o.items[i].total,
                          currency: currency,
                          decimals: decimals,
                          style: TextStyle(
                              fontWeight: FontWeight.w600))),
                ],
              ),
              if (i < o.items.length - 1) const Divider(height: 16),
            ],
            const Divider(),

            // ── Amounts ──
            if (o.subtotal > 0)
              _row(
                  'جمع جزء',
                  formatPrice(o.subtotal,
                      currency: currency, decimals: decimals)),
            if (o.shippingTotal > 0)
              _row(
                  'هزینه ارسال',
                  formatPrice(o.shippingTotal,
                      currency: currency, decimals: decimals)),
            if (o.discountTotal > 0)
              _row(
                  'تخفیف',
                  formatPrice(-o.discountTotal,
                      currency: currency, decimals: decimals)),
            if (o.totalTax > 0)
              _row(
                  'مالیات',
                  formatPrice(o.totalTax,
                      currency: currency, decimals: decimals)),
            if (o.appDiscountApplied) _row('تخفیف اپ', 'اعمال شد ✓'),
            _row(
              'مبلغ نهایی',
              formatPrice(o.total, currency: currency, decimals: decimals),
              bold: true,
            ),
            const Divider(),

            // ── Payment ──
            const Text('اطلاعات پرداخت',
                style:
                    TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (o.paymentMethod.isNotEmpty)
              _row('روش پرداخت', o.paymentMethod),
            if (o.transactionId.isNotEmpty)
              _row('کد پیگیری', o.transactionId),
            if (o.paymentMethod.isEmpty && o.transactionId.isEmpty)
              const Text('اطلاعات پرداخت ثبت نشده است'),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'این فاکتور به‌صورت خودکار توسط فروشگاه صادر شده است.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Label pinned right (start), value pinned left (end) — same box
  /// alignment as the order-detail page. Addresses use [_belowRow].
  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(
        fontWeight: bold ? FontWeight.w700 : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label:',
              style: style.copyWith(color: Colors.grey.shade700)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(value, textAlign: TextAlign.end, style: style),
          ),
        ],
      ),
    );
  }

  /// Address: label on its own line, value below it, full width.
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
