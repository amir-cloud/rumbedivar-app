import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_error.dart';
import '../models/cart.dart';
import '../providers/app_providers.dart';
import '../providers/cart_provider.dart';
import '../widgets/demo_image.dart';
import '../widgets/price.dart';

/// Local cart page (Issue #2 Step 4).
/// Kill-restart safe, clamped by max_quantity_per_item,
/// gated by min_order_amount with Persian message.
class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final boot = ref.watch(bootProvider);
    final minOrder = boot.maybeWhen(
        data: (b) => b.store.minOrderAmount, orElse: () => 0.0);
    final currency = boot.maybeWhen(
        data: (b) => b.store.currencySymbol, orElse: () => 'تومان');
    final decimals =
        boot.maybeWhen(data: (b) => b.store.numDecimals, orElse: () => 0);
    final blocked = cart.subtotal < minOrder && cart.items.isNotEmpty;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: !cart.loaded
          ? const Center(child: CircularProgressIndicator())
          : cart.items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('سبد خالی است'),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => context.go('/catalog'),
                        child: const Text('رفتن به دسته بندی ها'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: cart.items.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final it = cart.items[i];
                          return Card(
                            child: ListTile(
                              leading: it.image.isNotEmpty
                                  ? SizedBox(
                                      width: 56,
                                      height: 56,
                                      child: DemoImage(url: it.image, borderRadius: 8),
                                    )
                                  : const Icon(Icons.image),
                              title: Text(it.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              subtitle: PriceText(it.unitPrice,
                                  currency: currency, decimals: decimals),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove),
                                    onPressed: () => _setQuantity(
                                        context, ref, it, it.quantity - 1),
                                  ),
                                  Text('${it.quantity}'),
                                  IconButton(
                                    icon: const Icon(Icons.add),
                                    onPressed: () => _setQuantity(
                                        context, ref, it, it.quantity + 1),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border(
                            top: BorderSide(color: Colors.grey.shade300)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PriceText(
                            cart.subtotal,
                            currency: currency,
                            decimals: decimals,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          if (blocked)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'حداقل مبلغ سفارش ${formatPrice(minOrder, currency: currency, decimals: decimals)} است',
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              onPressed:
                                  blocked ? null : () => context.push('/checkout'),
                              child: const Text('ادامه به تسویه'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Future<void> _setQuantity(
    BuildContext context,
    WidgetRef ref,
    CartItem item,
    int quantity,
  ) async {
    try {
      await ref.read(cartProvider.notifier).setQty(
            item.productId,
            quantity,
            variationId: item.variationId,
          );
    } on AppError catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }
}
