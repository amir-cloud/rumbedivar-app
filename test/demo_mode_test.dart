import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/config/demo_config.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/models/product.dart';

void main() {
  test('demo catalog returns offline products without network', () async {
    final catalog = DemoCatalogService();
    final products = await catalog.getProducts(const ProductQuery(perPage: 12));
    expect(products, isNotEmpty);
    expect(products.length, greaterThanOrEqualTo(10));
  });

  test('demo catalog search filters in-memory', () async {
    final catalog = DemoCatalogService();
    final results =
        await catalog.getProducts(const ProductQuery(search: 'رژ لب'));
    expect(results, isNotEmpty);
    expect(results.first.name, contains('رژ لب'));
  });

  test('demo auth login succeeds offline', () async {
    final auth = DemoAuthService();
    final result = await auth.login('demo', 'demo');
    expect(result.success, isTrue);
    expect(result.token, isNotNull);
    // kDemoMode defaults to false unless compiled with the flag;
    // this just documents the flag exists.
    expect(kDemoMode, isFalse);
  });

  test('demo checkout validates DEMO10 coupon', () async {
    final checkout = DemoCheckoutService();
    final coupon = await checkout.validateCoupon('DEMO10');
    expect(coupon, isNotNull);
    expect(coupon!.code, 'DEMO10');
  });
}
