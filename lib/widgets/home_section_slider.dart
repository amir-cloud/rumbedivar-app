import 'dart:async';

import 'package:flutter/material.dart';

import 'home_product_card.dart';
import 'special_offers_slider.dart' show specialOfferCardWidth;

const _sectionSpacing = 10.0;

/// One page-builder section on Home: a titled product slider built from
/// the products of one or more categories (WP resolves the products; see
/// LandingData.homeSections). RTL PageView showing 2.5 cards in the
/// viewport (first card flush right via padEnds:false). A plain RTL
/// ListView only advances on a rightward drag, which reads as "not
/// working" to users swiping left. Autoplay is disabled by default;
/// pass [autoPlayInterval] to enable it.
class HomeSectionSlider extends StatefulWidget {
  const HomeSectionSlider({
    super.key,
    required this.title,
    required this.products,
    this.currency = '',
    this.cardHeight = 200,
    this.autoPlayInterval = Duration.zero,
    this.onProductTap,
    this.onViewAll,
  });

  /// Total card height in px (WP page-builder setting, 140–320).
  /// The image takes the top half.
  final int cardHeight;

  /// Autoplay cadence; [Duration.zero] disables autoplay.
  final Duration autoPlayInterval;

  /// Section title chosen in WP admin (falls back to first category name).
  final String title;

  /// Landing product maps ({id, name, image/images, price, regular_price,
  /// sale_price, on_sale}) resolved by the plugin for this section.
  final List<Map<String, dynamic>> products;
  final String currency;
  final ValueChanged<Map<String, dynamic>>? onProductTap;
  final VoidCallback? onViewAll;

  @override
  State<HomeSectionSlider> createState() => _HomeSectionSliderState();
}

class _HomeSectionSliderState extends State<HomeSectionSlider> {
  // Created lazily in LayoutBuilder: viewportFraction depends on width.
  PageController? _controller;
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = null;
    if (widget.products.length > 1 && widget.autoPlayInterval > Duration.zero) {
      _timer = Timer.periodic(widget.autoPlayInterval, (_) {
        final controller = _controller;
        if (controller == null ||
            !controller.hasClients ||
            widget.products.isEmpty) {
          return;
        }
        final next = (_index + 1) % widget.products.length;
        controller.animateToPage(
          next,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  void didUpdateWidget(HomeSectionSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.products.length != widget.products.length) {
      _index = 0;
      if (_controller?.hasClients ?? false) _controller!.jumpToPage(0);
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = widget.products;
    if (products.isEmpty) return const SizedBox.shrink();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF202333),
                  ),
                ),
              ),
              if (widget.onViewAll != null)
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: widget.onViewAll,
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
                            color: Color(0xFF777777),
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward,
                          size: 14,
                          color: Color(0xFF777777),
                          textDirection: TextDirection.rtl,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final viewportWidth = constraints.maxWidth;
              final cardWidth = specialOfferCardWidth(viewportWidth,
                  spacing: _sectionSpacing);
              final fraction =
                  ((cardWidth + _sectionSpacing) / viewportWidth)
                      .clamp(0.1, 1.0)
                      .toDouble();
              _controller ??= PageController(viewportFraction: fraction);
              return SizedBox(
                height: widget.cardHeight.toDouble(),
                child: PageView.builder(
                  key: ValueKey(products.length),
                  controller: _controller,
                  padEnds: false,
                  itemCount: products.length,
                  // No setState: nothing in the UI depends on _index, and
                  // rebuilding mid-animation cancels the page animation.
                  onPageChanged: (i) => _index = i,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsetsDirectional.only(
                        end: _sectionSpacing),
                    child: _productCard(products[i], cardWidth),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _productCard(Map<String, dynamic> p, double width) {
    return HomeProductCard(
      product: p,
      width: width,
      currency: widget.currency,
      bordered: true,
      onTap: widget.onProductTap == null ? null : () => widget.onProductTap!(p),
    );
  }
}