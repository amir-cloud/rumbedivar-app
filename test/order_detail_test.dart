import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/core/persian_date.dart';
import 'package:rumbedivar/demo/demo_data.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/models/customer.dart';
import 'package:rumbedivar/models/store_config.dart';
import 'package:rumbedivar/core/arabic_shaper.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/services/invoice_pdf_service.dart';
import 'package:rumbedivar/screens/order_detail_page.dart';
import 'package:rumbedivar/screens/order_invoice_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:rumbedivar/screens/orders_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('gregorianToJalali', () {
    test('Nowruz anchors', () {
      expect(gregorianToJalali(2024, 3, 20), (1403, 1, 1));
      expect(gregorianToJalali(2023, 3, 21), (1402, 1, 1));
      expect(gregorianToJalali(2025, 3, 21), (1404, 1, 1));
    });

    test('known mid-year dates', () {
      expect(gregorianToJalali(2000, 1, 1), (1378, 10, 11));
      expect(gregorianToJalali(2026, 10, 1), (1405, 7, 9));
    });
  });

  group('formatOrderDate', () {
    test('ISO -> Jalali with Persian digits', () {
      expect(formatOrderDate('2024-03-20T10:30:00+00:00'), '۱۴۰۳/۰۱/۰۱');
      expect(formatOrderDate('2026-10-01T12:00:00+00:00'), '۱۴۰۵/۰۷/۰۹');
    });

    test('already-Jalali demo strings pass through unchanged', () {
      expect(formatOrderDate('۱۴۰۳/۰۸/۰۱'), '۱۴۰۳/۰۸/۰۱');
    });

    test('empty stays empty', () {
      expect(formatOrderDate(''), '');
      expect(formatOrderDate('  '), '');
    });
  });

  group('OrderAddress', () {
    test('parses WC get_address shape', () {
      final a = OrderAddress.fromJson({
        'first_name': 'Sara',
        'last_name': 'Ahmadi',
        'phone': '0912',
        'email': 's@x.ir',
        'address_1': 'Valiasr 12',
        'city': 'Tehran',
        'state': 'Tehran',
        'postcode': '12345',
        'country': 'IR',
      });
      expect(a.fullName, 'Sara Ahmadi');
      expect(a.formatted, 'Valiasr 12، Tehran، Tehran، 12345، IR');
      expect(a.isEmpty, isFalse);
    });

    test('empty map is empty', () {
      expect(OrderAddress.fromJson(null).isEmpty, isTrue);
      expect(OrderAddress.fromJson({}).isEmpty, isTrue);
    });
  });

  group('OrderDetail.fromJson', () {
    test('parses recipient, amounts, items, transactions', () {
      final o = OrderDetail.fromJson({
        'success': true,
        'order': {
          'id': 101,
          'number': '101',
          'status': 'completed',
          'total': '89.98',
          'subtotal': '80.00',
          'shipping_total': '9.99',
          'discount_total': '5.00',
          'total_tax': '0.00',
          'payment_method_title': 'Cash on delivery',
          'transaction_id': 'TRX-1',
          'date_created': '2026-10-01T12:00:00+00:00',
          'date_paid': '2026-10-01T12:05:00+00:00',
          'date_completed': '2026-10-02T12:00:00+00:00',
          'shipping': {
            'first_name': 'Demo',
            'last_name': 'User',
            'phone': '555',
            'address_1': '123 Main St',
            'city': 'Springfield',
            'postcode': '62701',
            'country': 'US',
          },
          'billing': {
            'first_name': 'Demo',
            'last_name': 'User',
            'address_1': '123 Main St',
            'city': 'Springfield',
            'postcode': '62701',
            'country': 'US',
          },
          'items': [
            {
              'product_id': 41,
              'name': 'T-Shirt',
              'quantity': 1,
              'total': '29.99',
              'image': 'https://x.test/tee.jpg',
            },
          ],
          'transactions': [
            {'type': 'created', 'date': '2026-10-01T12:00:00+00:00', 'amount': 89.98},
            {
              'type': 'paid',
              'date': '2026-10-01T12:05:00+00:00',
              'amount': 89.98,
              'method': 'Cash on delivery',
              'reference': 'TRX-1',
            },
          ],
        },
      });

      expect(o.number, '101');
      expect(o.date, '2026-10-01T12:00:00+00:00');
      expect(o.shippingTotal, 9.99);
      expect(o.discountTotal, 5.00);
      expect(o.transactionId, 'TRX-1');
      expect(o.shipping.fullName, 'Demo User');
      expect(o.shipping.phone, '555');
      expect(o.shipping.formatted, contains('123 Main St'));
      expect(o.items.single.productId, 41);
      expect(o.items.single.image, 'https://x.test/tee.jpg');
      expect(o.transactions, hasLength(2));
      expect(o.transactions.last.type, 'paid');
      expect(o.transactions.last.reference, 'TRX-1');
    });

    test('synthesizes history when server omits transactions', () {
      final o = OrderDetail.fromJson({
        'order': {
          'id': 9,
          'number': '9',
          'status': 'processing',
          'total': '50',
          'payment_method_title': 'COD',
          'transaction_id': 'TRX-9',
          'date_created': '2026-01-01T00:00:00+00:00',
          'date_paid': '2026-01-01T01:00:00+00:00',
          'items': <dynamic>[],
        },
      });
      expect(o.transactions.map((t) => t.type), ['created', 'paid']);
      expect(o.transactions.last.reference, 'TRX-9');
    });
  });

  group('orderStatusTabFor', () {
    test('maps WC statuses to tabs', () {
      expect(orderStatusTabFor('pending'), OrderStatusTab.current);
      expect(orderStatusTabFor('processing'), OrderStatusTab.current);
      expect(orderStatusTabFor('on-hold'), OrderStatusTab.current);
      expect(orderStatusTabFor('wc-processing'), OrderStatusTab.current);
      expect(orderStatusTabFor('failed'), OrderStatusTab.current);
      expect(orderStatusTabFor('completed'), OrderStatusTab.delivered);
      expect(orderStatusTabFor('wc-completed'), OrderStatusTab.delivered);
      expect(orderStatusTabFor('cancelled'), OrderStatusTab.cancelled);
      expect(orderStatusTabFor('canceled'), OrderStatusTab.cancelled);
      expect(orderStatusTabFor('refunded'), OrderStatusTab.returned);
      expect(orderStatusTabFor('returned'), OrderStatusTab.returned);
    });
  });

  group('OrdersPage tabs (demo data)', () {
    testWidgets('orders split into status tabs with counts', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ordersServiceProvider.overrideWithValue(DemoOrdersService()),
            storeServiceProvider.overrideWithValue(DemoStoreService()),
          ],
          child: const MaterialApp(
            locale: Locale('fa', 'IR'),
            localizationsDelegates: [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: OrdersPage(),
          ),
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Tab labels with counts: جاری=processing+pending(2), بقیه هرکدام ۱.
      expect(find.textContaining('جاری'), findsWidgets);
      expect(find.textContaining('تحویل داده شده'), findsWidgets);
      expect(find.textContaining('لغو شده'), findsWidgets);
      expect(find.textContaining('مرجوع شده'), findsWidgets);
      // جاری tab is selected first: 9002 (processing) visible, 9004 not.
      expect(find.text('کد سفارش: 9002'), findsOneWidget);
      expect(find.text('کد سفارش: 9004'), findsNothing);

      await tester.ensureVisible(find.textContaining('لغو شده').first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.textContaining('لغو شده').first);
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('کد سفارش: 9004'), findsOneWidget);
      expect(find.text('کد سفارش: 9002'), findsNothing);
    });
  });

  group('OrderShipment', () {
    test('parses explicit server shipment', () {
      final o = OrderDetail.fromJson({
        'order': {
          'id': 101,
          'number': '101',
          'status': 'completed',
          'total': '10',
          'date_created': '2026-10-01T12:00:00+00:00',
          'items': <dynamic>[],
          'shipment': {
            'status': 'delivered',
            'tracking_number': 'SHIP-101',
            'carrier': 'DemoExpress',
            'method': 'Flat rate',
            'delivery_time': 'صبح',
            'delivery_method': 'courier_no_logo',
            'shipped_at': '2026-10-01T15:00:00+00:00',
            'estimated_delivery': '2026-10-02T12:00:00+00:00',
          },
        },
      });
      expect(o.shipment.status, 'delivered');
      expect(o.shipment.trackingNumber, 'SHIP-101');
      expect(o.shipment.carrier, 'DemoExpress');
      expect(o.shipment.method, 'Flat rate');
      expect(o.shipment.deliveryMethod, 'courier_no_logo');
      expect(o.shipment.isEmpty, isFalse);
    });

    test('derives status from order status when shipment absent', () {
      OrderShipment shipFor(String status) => OrderDetail.fromJson({
            'order': {
              'id': 1,
              'status': status,
              'total': 1,
              'items': <dynamic>[],
            },
          }).shipment;
      expect(shipFor('pending').status, 'awaiting');
      expect(shipFor('processing').status, 'preparing');
      expect(shipFor('completed').status, 'delivered');
      expect(shipFor('cancelled').status, 'cancelled');
      expect(shipFor('refunded').status, 'returned');
      expect(shipFor('wc-completed').status, 'delivered');
    });

    test('tracking number upgrades preparing to shipped', () {
      final o = OrderDetail.fromJson({
        'order': {
          'id': 1,
          'status': 'processing',
          'total': 1,
          'tracking_number': 'TRK-9',
          'items': <dynamic>[],
        },
      });
      expect(o.shipment.status, 'shipped');
      expect(o.shipment.trackingNumber, 'TRK-9');
    });
  });

  group('shapeArabicVisual', () {
    test('shapes سلام to presentation forms in visual order', () {
      final out = shapeArabicVisual('سلام');
      expect(out.runes.toList(), [0x645, 0xFEFC, 0xFEB3]);
    });

    test('shapes Persian-specific letters (چ)', () {
      final out = shapeArabicVisual('چالش');
      expect(out.runes.toList(), [0xFEB6, 0xFEDF, 0xFE8E, 0xFB7C]);
    });

    test('leaves Latin tracking codes untouched (modulo surrounding ws)', () {
      expect(shapeArabicVisual('SHIP-9001-DEMO').trim(), 'SHIP-9001-DEMO');
    });
  });

  group('InvoicePdfService', () {
    test('builds a valid PDF for the demo order', () async {
      final regular =
          await File('assets/fonts/IRANSans-Regular.ttf').readAsBytes();
      final bold =
          await File('assets/fonts/IRANSans-Bold.ttf').readAsBytes();
      final bytes = await const InvoicePdfService().build(
        demoOrderDetail,
        storeName: demoStore.name,
        storeUrl: demoStore.url,
        statusLabel: 'تکمیل شده',
        currency: 'تومان',
        decimals: 0,
        regularFontBytes: regular,
        boldFontBytes: bold,
      );
      expect(bytes.length, greaterThan(2000));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });

  group('StoreInfo invoice fields', () {
    test('parses store_name/store_url from GET /store', () {
      final s = StoreInfo.fromJson({
        'store_name': 'Rumbedivar Demo Store',
        'store_url': 'http://localhost:8000',
        'currency_symbol': '\$',
        'num_decimals': 2,
      });
      expect(s.name, 'Rumbedivar Demo Store');
      expect(s.url, 'http://localhost:8000');
    });

    test('defaults empty on old payloads', () {
      final s = StoreInfo.fromJson({'currency_symbol': 'تومان'});
      expect(s.name, '');
      expect(s.url, '');
    });
  });

  group('OrderInvoicePage (demo data)', () {
    testWidgets('shows seller, buyer, items, amounts, payment ref',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ordersServiceProvider.overrideWithValue(DemoOrdersService()),
            storeServiceProvider.overrideWithValue(DemoStoreService()),
            bootProvider.overrideWith((ref) async => (
                  store: demoStore,
                  config: demoConfig,
                  landing: demoLanding,
                )),
          ],
          child: const MaterialApp(
            locale: Locale('fa', 'IR'),
            localizationsDelegates: [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: OrderInvoicePage(id: 9001),
          ),
        ),
      );
      for (var i = 0; i < 35; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('فاکتور فروش'), findsWidgets);
      expect(find.text('روم به دیوار'), findsWidgets);
      expect(find.textContaining('کد سفارش'), findsWidgets);
      expect(find.textContaining('کاربر نمایشی'), findsWidgets);
      expect(find.textContaining('کرم مرطوب‌کننده'), findsWidgets);
      expect(find.textContaining('مبلغ نهایی'), findsWidgets);
      expect(find.textContaining('TRX-9001-DEMO'), findsWidgets);
      expect(find.text('دانلود PDF'), findsOneWidget);
      expect(find.text('کپی متن فاکتور'), findsNothing);
      expect(find.byIcon(Icons.download_outlined), findsOneWidget);
    });
  });

  group('OrderDetailPage (demo data)', () {
    testWidgets('shows code/date, recipient, address, review, transactions',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ordersServiceProvider.overrideWithValue(DemoOrdersService()),
            storeServiceProvider.overrideWithValue(DemoStoreService()),
          ],
          child: const MaterialApp(
            locale: Locale('fa', 'IR'),
            localizationsDelegates: [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: OrderDetailPage(id: 9001),
          ),
        ),
      );
      // Demo services use Future.delayed — pump in fake-async steps.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('کد سفارش: 9001'), findsOneWidget);
      expect(find.textContaining('تاریخ سفارش'), findsWidgets);
      expect(find.text('مشاهده فاکتور'), findsOneWidget);
      expect(find.text('اطلاعات تحویل‌گیرنده'), findsOneWidget);
      expect(find.textContaining('کاربر نمایشی'), findsWidgets);
      // Address value sits BELOW its label.
      final addressLabel = tester.getTopLeft(find.text('آدرس تحویل:'));
      final addressValue =
          tester.getTopLeft(find.textContaining('خیابان ولیعصر'));
      expect(addressValue.dy, greaterThan(addressLabel.dy));
      // مبلغ کل: عنوان سمت راست، مقدار چسبیده به لبه چپ کارت.
      // بررسی لبه واقعی گلیف‌ها (نه ابتدای ویجت Text که تمام عرض را می‌گیرد).
      final amountLabel = tester.getTopLeft(find.text('مبلغ کل:'));
      final amountPara = tester.renderObject<RenderParagraph>(
          find.textContaining('۵۲۰٬۰۰۰').first);
      final glyphBoxes = amountPara.getBoxesForSelection(TextSelection(
        baseOffset: 0,
        extentOffset: amountPara.text.toPlainText().length,
      ));
      final glyphGlobalLeft =
          amountPara.localToGlobal(Offset(glyphBoxes.first.left, 0)).dx;
      expect(glyphGlobalLeft, lessThan(48));
      expect(glyphGlobalLeft, lessThan(amountLabel.dx));

      // Shipment (مرسوله) card is below the recipient card in the
      // initial viewport/cache — assert before scrolling it away.
      expect(find.text('مرسوله'), findsOneWidget);
      expect(find.textContaining('کد رهگیری'), findsWidgets);
      expect(find.textContaining('SHIP-9001-DEMO'), findsWidgets);
      expect(find.text('تحویل داده شده'), findsWidgets);
      expect(find.text('ثبت سفارش'), findsWidgets);

      // Scroll the rest of the list into view (lazy ListView).
      await tester.drag(find.byType(ListView), const Offset(0, -1500));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('تاریخچه تراکنش‌ها'), findsOneWidget);
      expect(find.text('جزئیات پرداخت'), findsOneWidget);
      expect(find.text('ثبت نظر'), findsNWidgets(2));
      // Item thumbnails + icon review buttons.
      expect(find.byType(CachedNetworkImage), findsNWidgets(2));
      expect(find.byIcon(Icons.rate_review_outlined), findsNWidgets(2));
      expect(find.byType(ElevatedButton), findsWidgets);
      expect(find.textContaining('TRX-9001-DEMO'), findsWidgets);
    });
  });
}
