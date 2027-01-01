import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/result.dart';
import '../models/cart.dart';
import '../models/product.dart';
import '../services/cart_service.dart';
import 'app_providers.dart';

/// Local cart (Issue #2 Step 4 decision).
/// Riverpod + encrypted storage — survives kill-restart, excluded from
/// Auto Backup, never in plaintext prefs (discreet-commerce PII).
class CartState {
  final List<CartItem> items;
  final bool loaded;
  const CartState({this.items = const [], this.loaded = false});

  double get subtotal =>
      items.fold<double>(0, (s, i) => s + i.total);
  int get count => items.fold<int>(0, (s, i) => s + i.quantity);

  CartState copyWith({List<CartItem>? items, bool? loaded}) =>
      CartState(items: items ?? this.items, loaded: loaded ?? this.loaded);
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier(this._ref, this._service, [FlutterSecureStorage? storage])
      : _secure = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                  accessibility: KeychainAccessibility.first_unlock_this_device),
            ),
        super(const CartState()) {
    _ready = _restore();
  }
  final Ref _ref;
  final CartService _service;
  final FlutterSecureStorage _secure;
  late final Future<void> _ready;
  static const _key = 'local_cart_v1';

  int get _maxQty {
    try {
      final boot = _ref.read(bootProvider).maybeWhen(
            data: (b) => b.store.maxQuantityPerItem,
            orElse: () => 99,
          );
      return boot <= 0 ? 99 : boot;
    } catch (_) {
      return 99;
    }
  }

  Future<void> _restore() async {
    try {
      final raw = await _secure.read(key: _key);
      List<CartItem> list = const [];
      if (raw == null || raw.isEmpty) {
        // Best-effort: wipe legacy plaintext prefs cart if present.
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_key);
        } catch (e) {
          debugLog(e);
        }
      } else {
        list = (jsonDecode(raw) as List)
            .whereType<Map<String, dynamic>>()
            .map(CartItem.fromJson)
            .where((i) => i.productId != 0 && i.quantity > 0)
            .toList();
      }
      state = CartState(items: list, loaded: true);
      if (_service.isRemote) {
        try {
          final remoteItems = await _service.getCart();
          final items = remoteItems.isEmpty && list.isNotEmpty
              ? await _service.syncCart(list)
              : remoteItems;
          state = CartState(items: items, loaded: true);
          await _persist();
        } catch (e) {
          debugLog(e);
        }
      }
    } catch (e) {
      debugLog(e);
      state = state.copyWith(loaded: true);
    }
  }

  Future<void> _persist() async {
    try {
      await _secure.write(
          key: _key,
          value: jsonEncode(state.items.map((e) => e.toJson()).toList()));
    } catch (e) {
      debugLog(e);
    }
  }

  int _clamp(int qty) {
    if (qty < 1) return 1;
    if (qty > _maxQty) return _maxQty;
    return qty;
  }

  Future<void> add(Product p,
      {int qty = 1,
      int variationId = 0,
      Map<String, dynamic>? variation,
      String? priceRaw}) async {
    await _ready;
    final q = _clamp(qty);
    final idx = state.items.indexWhere((e) =>
        e.productId == p.id && e.variationId == variationId);
    final next = List<CartItem>.from(state.items);
    if (idx >= 0) {
      final cur = state.items[idx];
      next[idx] = cur.copyWith(quantity: _clamp(cur.quantity + q));
    } else {
      next.add(CartItem.fromProduct(p,
          qty: q,
          variationId: variationId,
          variation: variation,
          priceRaw: priceRaw));
    }
    final items = _service.isRemote ? await _service.syncCart(next) : next;
    state = state.copyWith(items: items, loaded: true);
    await _persist();
  }

  Future<void> setQty(int productId, int qty, {int variationId = 0}) async {
    await _ready;
    if (qty <= 0) {
      await remove(productId, variationId: variationId);
      return;
    }
    final next = state.items
        .map((e) => e.productId == productId && e.variationId == variationId
            ? e.copyWith(quantity: _clamp(qty))
            : e)
        .toList();
    await _saveItems(next);
  }

  Future<void> remove(int productId, {int variationId = 0}) async {
    await _ready;
    final next = state.items
            .where((e) => !(e.productId == productId &&
                e.variationId == variationId))
            .toList();
    await _saveItems(next);
  }

  Future<void> clear({bool syncRemote = true}) async {
    await _ready;
    if (_service.isRemote && syncRemote) await _service.clearCart();
    state = const CartState(items: [], loaded: true);
    await _persist();
  }

  Future<void> _saveItems(List<CartItem> items) async {
    final savedItems =
        _service.isRemote ? await _service.syncCart(items) : items;
    state = state.copyWith(items: savedItems, loaded: true);
    await _persist();
  }
}

final cartProvider =
    StateNotifierProvider<CartNotifier, CartState>(
        (ref) => CartNotifier(ref, ref.watch(cartServiceProvider)));
