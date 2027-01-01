import 'package:flutter/material.dart';

import '../models/product_prices.dart';
import 'home_product_card.dart';

export '../models/product_prices.dart'
    show
        discountPercentOf,
        isDiscountedOffer,
        landingProductImage,
        landingProductRegularPrice,
        landingProductSalePrice,
        parseOfferPrice,
        specialOfferCardWidth;

const _offerRed = Color(0xFFE53935);
const _offerSpacing = 10.0;

/// "تخفیفات ویژه" red box: RTL-only horizontal slider showing 2.5 product
/// cards in the viewport, a «مشاهده همه» button opposite the title, and a
/// final «مشاهده همه» card as the last slide.
class SpecialOffersSlider extends StatelessWidget {
  const SpecialOffersSlider({
    super.key,
    required this.products,
    this.currency = '',
    this.onProductTap,
    this.onViewAll,
  });

  /// Landing featured maps ({id, name, image/images, price, regular_price,
  /// sale_price, on_sale}); already filtered to discounted items by caller.
  final List<Map<String, dynamic>> products;
  final String currency;
  final ValueChanged<Map<String, dynamic>>? onProductTap;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          color: _offerRed,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.local_offer_outlined,
                    color: Colors.black, size: 22),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'تخفیفات ویژه',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: onViewAll,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'مشاهده همه',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 4),
                        // arrow_forward + RTL flips it to point left (forward in RTL);
                        // arrow_back would flip to pointing right.
                        Icon(
                          Icons.arrow_forward,
                          size: 16,
                          color: Colors.black,
                          textDirection: TextDirection.rtl,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (products.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'محصولی برای نمایش نیست',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final cardWidth =
                      specialOfferCardWidth(constraints.maxWidth);
                  return SizedBox(
                    height: 208,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: products.length + 1,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: _offerSpacing),
                      itemBuilder: (context, i) {
                        if (i == products.length) {
                          return _viewAllCard(cardWidth);
                        }
                        return _productCard(products[i], cardWidth);
                      },
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _productCard(Map<String, dynamic> p, double width) {
    return HomeProductCard(
      product: p,
      width: width,
      currency: currency,
      onTap: onProductTap == null ? null : () => onProductTap!(p),
    );
  }
  Widget _viewAllCard(double width) {
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onViewAll,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _offerRed.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward,
                  color: Colors.black,
                  size: 24,
                  textDirection: TextDirection.rtl,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'مشاهده همه',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF202333),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
