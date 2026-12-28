import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/arabic_shaper.dart';
import '../core/persian_date.dart';
import '../models/customer.dart';
import '../widgets/price.dart';

/// Builds the downloadable invoice PDF from an [OrderDetail].
///
/// Persian text is pre-shaped to visual order via [shapeArabicVisual]
/// and rendered left-to-right, so the PDF does not depend on the
/// `use_bidi=false` build flag the pdf package would otherwise need.
class InvoicePdfService {
  const InvoicePdfService();

  static const String _regularAsset = 'assets/fonts/IRANSans-Regular.ttf';
  static const String _boldAsset = 'assets/fonts/IRANSans-Bold.ttf';

  Future<Uint8List> build(
    OrderDetail o, {
    required String storeName,
    required String storeUrl,
    required String statusLabel,
    required String currency,
    required int decimals,
    Uint8List? regularFontBytes,
    Uint8List? boldFontBytes,
  }) async {
    final Uint8List regularBytes = regularFontBytes ??
        await rootBundle.load(_regularAsset).then((b) => b.buffer.asUint8List());
    final Uint8List boldBytes = boldFontBytes ??
        await rootBundle.load(_boldAsset).then((b) => b.buffer.asUint8List());
    final font = pw.Font.ttf(regularBytes.buffer.asByteData());
    final fontBold = pw.Font.ttf(boldBytes.buffer.asByteData());

    pw.TextStyle style(double size, {bool bold = false, PdfColor? color}) =>
        pw.TextStyle(
          font: bold ? fontBold : font,
          fontSize: size,
          color: color ?? PdfColors.black,
        );

    // Pre-shaped visual-order Persian, drawn LTR (no package bidi pass).
    // Bidi control marks the shaper inserts (LRM/RLM/embeds) are stripped:
    // IRANSans has no glyphs for them and they render as blanks/warnings.
    final bidiMarks = RegExp(r'[\u200e\u200f\u202a-\u202e﻿]');
    pw.Widget t(String text, pw.TextStyle s) => pw.Text(
          shapeArabicVisual(text).replaceAll(bidiMarks, '').trim(),
          style: s,
          textDirection: pw.TextDirection.ltr,
        );

    final brand = PdfColor.fromHex('#C30960');
    final grey = PdfColor.fromHex('#666666');
    final buyer = o.billing.isEmpty ? o.shipping : o.billing;
    final delivery = o.shipping.isEmpty ? o.billing : o.shipping;

    pw.Widget row(String label, String value, {bool bold = false}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 6),
          child: pw.Row(
            children: [
              t('$label:', style(11, bold: bold, color: grey)),
              pw.Spacer(),
              pw.Flexible(child: t(value, style(11, bold: bold))),
            ],
          ),
        );

    String money(double v) =>
        formatPrice(v, currency: currency, decimals: decimals);

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // ── Header ──
                pw.Center(
                  child: pw.Column(
                    children: [
                      t(storeName.isEmpty ? 'فروشگاه' : storeName,
                          style(20, bold: true)),
                      pw.SizedBox(height: 4),
                      t('فاکتور فروش', style(14, color: grey)),
                      if (storeUrl.isNotEmpty)
                        pw.Text(storeUrl,
                            style: style(10, color: grey),
                            textDirection: pw.TextDirection.ltr),
                    ],
                  ),
                ),
                pw.SizedBox(height: 16),
                pw.Divider(color: brand, thickness: 1.5),
                row('کد سفارش', o.number.isNotEmpty ? o.number : '${o.id}',
                    bold: true),
                row('تاریخ سفارش', formatOrderDate(o.date)),
                row('وضعیت سفارش', statusLabel),
                if (o.datePaid.isNotEmpty)
                  row('تاریخ پرداخت', formatOrderDate(o.datePaid)),
                pw.Divider(),
                // ── Buyer / delivery ──
                t('اطلاعات خریدار و تحویل', style(13, bold: true)),
                pw.SizedBox(height: 8),
                if (!buyer.isEmpty) ...[
                  if (buyer.fullName.isNotEmpty)
                    row('خریدار', buyer.fullName),
                  if (buyer.phone.isNotEmpty) row('تلفن', buyer.phone),
                  if (buyer.email.isNotEmpty) row('ایمیل', buyer.email),
                ],
                if (!delivery.isEmpty && delivery.formatted.isNotEmpty)
                  row('نشانی تحویل', delivery.formatted),
                if (buyer.isEmpty && delivery.isEmpty)
                  t('اطلاعات خریدار ثبت نشده است', style(11, color: grey)),
                pw.Divider(),
                // ── Items ──
                pw.Table(
                  columnWidths: const {
                    0: pw.FlexColumnWidth(4),
                    1: pw.FlexColumnWidth(1),
                    2: pw.FlexColumnWidth(2),
                  },
                  children: [
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: t('کالا', style(11, bold: true))),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Center(
                                child: t('تعداد', style(11, bold: true)))),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: t('مبلغ', style(11, bold: true))),
                      ],
                    ),
                    for (var i = 0; i < o.items.length; i++)
                      pw.TableRow(
                        children: [
                          pw.Padding(
                              padding: const pw.EdgeInsets.all(6),
                              child: t('${i + 1}. ${o.items[i].name}',
                                  style(11))),
                          pw.Padding(
                              padding: const pw.EdgeInsets.all(6),
                              child: pw.Center(
                                  child: pw.Text('${o.items[i].quantity}',
                                      style: style(11),
                                      textDirection: pw.TextDirection.ltr))),
                          pw.Padding(
                              padding: const pw.EdgeInsets.all(6),
                              child: t(money(o.items[i].total),
                                  style(11, bold: true))),
                        ],
                      ),
                  ],
                ),
                if (o.items.isEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 8),
                    child: t('قلمی در این سفارش ثبت نشده است',
                        style(11, color: grey)),
                  ),
                pw.Divider(),
                // ── Amounts ──
                if (o.subtotal > 0) row('جمع جزء', money(o.subtotal)),
                if (o.shippingTotal > 0)
                  row('هزینه ارسال', money(o.shippingTotal)),
                if (o.discountTotal > 0)
                  row('تخفیف', money(-o.discountTotal)),
                if (o.totalTax > 0) row('مالیات', money(o.totalTax)),
                if (o.appDiscountApplied) row('تخفیف اپ', 'اعمال شد'),
                row('مبلغ نهایی', money(o.total), bold: true),
                pw.Divider(),
                // ── Payment ──
                t('اطلاعات پرداخت', style(13, bold: true)),
                pw.SizedBox(height: 8),
                if (o.paymentMethod.isNotEmpty)
                  row('روش پرداخت', o.paymentMethod),
                if (o.transactionId.isNotEmpty)
                  row('کد پیگیری', o.transactionId),
                if (o.paymentMethod.isEmpty && o.transactionId.isEmpty)
                  t('اطلاعات پرداخت ثبت نشده است', style(11, color: grey)),
                pw.SizedBox(height: 24),
                pw.Center(
                  child: t('این فاکتور به‌صورت خودکار توسط فروشگاه صادر شده است.',
                      style(9, color: grey)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return doc.save();
  }
}
