import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/models/cart.dart';
import 'package:rumbedivar/models/landing.dart';
import 'package:rumbedivar/models/product.dart';
import 'package:rumbedivar/models/store_config.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/providers/cart_provider.dart';
import 'package:rumbedivar/services/cart_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingCartService implements CartService {
  List<CartItem> syncedItems = const [];

  @override
  bool get isRemote => true;

  @override
  Future<List<CartItem>> getCart() async => const [];

  @override
  Future<List<CartItem>> syncCart(List<CartItem> items) async {
    syncedItems = items;
    return items;
  }

  @override
  Future<void> clearCart() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'cart notifier synchronizes item changes to WooCommerce service',
    () async {
      SharedPreferences.setMockInitialValues({});
      final secureValues = <String, String>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (call) async {
              final key = call.arguments['key'] as String?;
              switch (call.method) {
                case 'read':
                  return key == null ? null : secureValues[key];
                case 'write':
                  if (key != null) {
                    secureValues[key] = call.arguments['value'] as String;
                  }
                  return null;
                case 'delete':
                  if (key != null) secureValues.remove(key);
                  return null;
                case 'deleteAll':
                  secureValues.clear();
                  return null;
                default:
                  return null;
              }
            },
          );

      final service = _RecordingCartService();
      final container = ProviderContainer(
        overrides: [
          cartServiceProvider.overrideWithValue(service),
          bootProvider.overrideWith(
            (ref) async => (
              store: const StoreInfo(),
              config: const AppConfig(),
              landing: const LandingData(),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(cartProvider.notifier);
      for (
        var attempt = 0;
        attempt < 20 && !container.read(cartProvider).loaded;
        attempt++
      ) {
        await Future<void>.delayed(Duration.zero);
      }

      await notifier.add(
        const Product(id: 37, name: 'Timed sale', price: '125'),
        qty: 2,
      );

      expect(service.syncedItems, hasLength(1));
      expect(service.syncedItems.single.productId, 37);
      expect(service.syncedItems.single.quantity, 2);
      expect(container.read(cartProvider).count, 2);
    },
  );
}
