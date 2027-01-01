import '../models/product.dart';

/// Local cart item — price snapshot from catalog at add time.
/// Server totals remain authoritative at POST /checkout (Step 5).
class CartItem {
  final int productId;
  final int variationId;
  final String cartItemKey;
  final Map<String, dynamic> variation;
  final String name;
  final String image;
  final String priceRaw;
  final double unitPrice;
  final int quantity;

  const CartItem({
    required this.productId,
    this.variationId = 0,
    this.cartItemKey = '',
    this.variation = const {},
    this.name = '',
    this.image = '',
    this.priceRaw = '',
    this.unitPrice = 0,
    this.quantity = 1,
  });

  static double _parsePrice(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned) ?? 0;
  }

  factory CartItem.fromProduct(Product p,
      {int qty = 1,
      int variationId = 0,
      Map<String, dynamic>? variation,
      String? priceRaw}) {
    final raw = priceRaw ??
        (p.salePrice.isNotEmpty
            ? p.salePrice
            : (p.price.isNotEmpty ? p.price : p.regularPrice));
    return CartItem(
      productId: p.id,
      variationId: variationId,
      variation: variation ?? const {},
      name: p.name,
      image: p.image,
      priceRaw: raw,
      unitPrice: _parsePrice(raw),
      quantity: qty,
    );
  }

  CartItem copyWith(
          {int? quantity, int? variationId, Map<String, dynamic>? variation}) =>
      CartItem(
        productId: productId,
        variationId: variationId ?? this.variationId,
        cartItemKey: cartItemKey,
        variation: variation ?? this.variation,
        name: name,
        image: image,
        priceRaw: priceRaw,
        unitPrice: unitPrice,
        quantity: quantity ?? this.quantity,
      );

  double get total => unitPrice * quantity;

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'variation_id': variationId,
        if (cartItemKey.isNotEmpty) 'cart_item_key': cartItemKey,
        if (variation.isNotEmpty) 'variation': variation,
        'name': name,
        'image': image,
        'priceRaw': priceRaw,
        'unitPrice': unitPrice,
        'quantity': quantity,
      };

  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
        productId: ((j['product_id'] ?? j['productId'] ?? 0) as num?)?.toInt() ?? 0,
        variationId:
            ((j['variation_id'] ?? j['variationId'] ?? 0) as num?)?.toInt() ?? 0,
        cartItemKey: (j['cart_item_key'] ?? j['cartItemKey'] ?? '').toString(),
        variation: j['variation'] is Map
            ? Map<String, dynamic>.from(j['variation'] as Map)
            : const {},
        name: (j['name'] ?? '').toString(),
        image: (j['image'] ?? '').toString(),
        priceRaw: (j['priceRaw'] ?? '').toString(),
        unitPrice: ((j['unitPrice'] ?? 0) as num?)?.toDouble() ?? 0,
        quantity: ((j['quantity'] ?? 1) as num?)?.toInt() ?? 1,
      );

  factory CartItem.fromWooCartJson(Map<String, dynamic> j) {
    final price = (j['price'] ?? '').toString();
    return CartItem(
      productId:
          ((j['product_id'] ?? j['productId'] ?? 0) as num?)?.toInt() ?? 0,
      variationId:
          ((j['variation_id'] ?? j['variationId'] ?? 0) as num?)?.toInt() ?? 0,
      cartItemKey: (j['key'] ?? j['cart_item_key'] ?? '').toString(),
      variation: j['variation'] is Map
          ? Map<String, dynamic>.from(j['variation'] as Map)
          : const {},
      name: (j['name'] ?? '').toString(),
      image: (j['image'] ?? '').toString(),
      priceRaw: price,
      unitPrice: _parsePrice(price),
      quantity: ((j['quantity'] ?? 1) as num?)?.toInt() ?? 1,
    );
  }

  /// Payload shape for POST /checkout and POST /orders {items[]}.
  /// variation_id omitted when 0 to keep legacy tests/servers happy.
  Map<String, dynamic> toOrderItem() => {
        'product_id': productId,
        if (variationId != 0) 'variation_id': variationId,
        if (variation.isNotEmpty) 'variation': variation,
        'quantity': quantity,
      };
}
