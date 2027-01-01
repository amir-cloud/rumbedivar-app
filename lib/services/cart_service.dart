import '../core/api_client.dart';
import '../core/app_error.dart';
import '../models/cart.dart';

abstract interface class CartService {
  bool get isRemote;

  Future<List<CartItem>> getCart();
  Future<List<CartItem>> syncCart(List<CartItem> items);
  Future<void> clearCart();
}

class LocalCartService implements CartService {
  const LocalCartService();

  @override
  bool get isRemote => false;

  @override
  Future<List<CartItem>> getCart() async => const [];

  @override
  Future<List<CartItem>> syncCart(List<CartItem> items) async => items;

  @override
  Future<void> clearCart() async {}
}

class WooCommerceCartService implements CartService {
  WooCommerceCartService(this._api);

  final ApiClient _api;

  @override
  bool get isRemote => true;

  @override
  Future<List<CartItem>> getCart() async => _parseCart(await _api.get('/cart'));

  @override
  Future<List<CartItem>> syncCart(List<CartItem> items) async => _parseCart(
    await _api.post('/cart/sync', {
      'items': items.map((item) => item.toOrderItem()).toList(),
    }),
  );

  @override
  Future<void> clearCart() async {
    final response = await _api.delete('/cart');
    _parseCart(response);
  }

  List<CartItem> _parseCart(dynamic response) {
    if (response is! Map<String, dynamic> ||
        response['cart'] is! Map<String, dynamic> ||
        (response['cart'] as Map<String, dynamic>)['items'] is! List) {
      throw const AppError(
        'invalid_cart_response',
        'پاسخ سبد خرید نامعتبر است',
      );
    }
    return ((response['cart'] as Map<String, dynamic>)['items'] as List)
        .whereType<Map>()
        .map(
          (item) => CartItem.fromWooCartJson(Map<String, dynamic>.from(item)),
        )
        .where((item) => item.productId > 0 && item.quantity > 0)
        .toList();
  }
}
