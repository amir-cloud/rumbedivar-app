import 'package:flutter/material.dart';

import '../models/product_colors.dart';
import '../models/product_prices.dart';
import 'demo_image.dart';

/// Text with a very thin (0.5px) hairline drawn across its middle —
/// thinner and more precise than a TextDecoration strikethrough.
class ThinStrikeText extends StatelessWidget {
  const ThinStrikeText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final lineColor = style.decorationColor ?? style.color ?? _cardMuted;
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.copyWith(decoration: TextDecoration.none),
        ),
        Positioned(
          left: 0,
          right: 0,
          child: Container(height: 0.5, color: lineColor),
        ),
      ],
    );
  }
}

const _cardRed = Color(0xFFE53935);
const _cardInk = Color(0xFF202333);
const _cardMuted = Color(0xFF777777);

/// Shared product card for Home rails (special offers + page-builder
/// sections): image, name, rating + color swatches, short description,
/// and a bold price pinned to the bottom-left with the red discount
/// badge and the faded, thin-strikethrough original price above it.
class HomeProductCard extends StatelessWidget {
  const HomeProductCard({
    super.key,
    required this.product,
    required this.width,
    this.currency = '',
    this.bordered = false,
    this.onTap,
  });

  final Map<String, dynamic> product;
  final double width;
  final String currency;
  final bool bordered;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final pid = p['id'];
    final percent = discountPercentOf(p);
    final regular = landingProductRegularPrice(p);
    final price = landingProductSalePrice(p);
    final image = landingProductImage(p);
    final colors = productColorsOf(p);
    final rating = productRatingOf(p);
    final ratingCount = productRatingCountOf(p);
    final shortDesc = productShortDescriptionOf(p);
    final showOldPrice = regular.isNotEmpty && regular != price;

    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: pid != null && onTap != null ? onTap : null,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: bordered
                ? Border.all(color: const Color(0xFFE4E1DC))
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: image.isNotEmpty
                    ? DemoImage(url: image, borderRadius: 0)
                    : const Center(child: Icon(Icons.image_outlined)),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${p['name'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _cardInk,
                      ),
                    ),
                    if (rating > 0 || colors.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          if (rating > 0)
                            Expanded(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star_rounded,
                                      color: Color(0xFFFFB547), size: 13),
                                  const SizedBox(width: 2),
                                  Flexible(
                                    child: Text(
                                      rating.toStringAsFixed(1),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: _cardInk,
                                      ),
                                    ),
                                  ),
                                  if (ratingCount > 0)
                                    Flexible(
                                      child: Text(
                                        ' ($ratingCount)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 10, color: _cardMuted),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          for (var i = 0; i < colors.length; i++) ...[
                            if (i > 0) const SizedBox(width: 4),
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: colors[i],
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.black12),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                    if (shortDesc.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        shortDesc,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: _cardMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (percent != null || showOldPrice)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (percent != null && percent > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _cardRed,
                                        borderRadius:
                                            BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '٪$percent',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  if (percent != null &&
                                      percent > 0 &&
                                      showOldPrice)
                                    const SizedBox(width: 6),
                                  if (showOldPrice)
                                    ThinStrikeText(
                                      regular,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _cardMuted.withValues(
                                            alpha: 0.55),
                                        decorationColor: _cardMuted
                                            .withValues(alpha: 0.55),
                                      ),
                                    ),
                                ],
                              ),
                            if (percent != null || showOldPrice)
                              const SizedBox(height: 3),
                            Text(
                              price.isEmpty
                                  ? '—'
                                  : (currency.isEmpty
                                      ? price
                                      : '$price $currency'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: _cardInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
