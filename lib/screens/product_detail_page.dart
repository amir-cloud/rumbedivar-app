import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../core/router_support.dart';
import '../core/app_error.dart';
import '../core/persian_date.dart';

import '../models/order.dart';
import '../models/product.dart';
import '../models/product_colors.dart';
import '../models/store_config.dart';
import '../providers/app_providers.dart';
import '../providers/cart_provider.dart';
import '../theme/negarshop_theme.dart';
import '../widgets/button_styles/styled_button.dart';
import '../widgets/demo_image.dart';
import '../widgets/home_product_card.dart';

/// Negarshop single-product theme port (Flutter).
///
/// Mirrors `woocommerce/content-single-product.php` structure:
///  product-header = actions | gallery (sticky, sale-timer) | details
///    details = title-box + [content | cart-box sticky] + footer-features
///  related + short-description
///  tabs (description / attributes / reviews / Q&A) + sidebar cart-box
///
/// Mobile-first, RTL. Desktop (>=900px) shows gallery + info side-by-side,
/// like the web two-column `.product-header`.
class ProductDetailPage extends ConsumerWidget {
  const ProductDetailPage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(productDetailProvider(id));
    final reviews = ref.watch(productReviewsProvider(id));
    final cartCount = ref.watch(cartProvider).count;
    final pageBackground =
        parseHexColor(
          ref
              .watch(bootProvider)
              .maybeWhen(
                data: (b) => b.config.appearance.pageBackgroundColor,
                orElse: () => null,
              ),
        ) ??
        NegarColors.pageBg;
    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        title: const Text('جزئیات محصول'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.popOrGo('/catalog'),
        ),
        actions: [
          Badge(
            isLabelVisible: cartCount > 0,
            label: Text(cartCount > 99 ? '99+' : '$cartCount'),
            child: IconButton(
              tooltip: 'سبد خرید',
              icon: const Icon(Icons.shopping_cart_outlined),
              onPressed: () => context.go('/cart'),
            ),
          ),
          IconButton(
            tooltip: 'جستجو',
            icon: const Icon(Icons.search),
            onPressed: () => context.go('/search'),
          ),
          IconButton(
            tooltip: 'اشتراک‌گذاری',
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'پیوند محصول کپی شد',
                    textDirection: TextDirection.rtl,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(productDetailProvider(id));
            ref.invalidate(productReviewsProvider(id));
          },
          child: detail.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      const Text('خطا در بارگذاری محصول'),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () =>
                            ref.invalidate(productDetailProvider(id)),
                        child: const Text('تلاش مجدد'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            data: (p) {
              if (p == null) {
                return ListView(
                  children: const [
                    Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('محصول یافت نشد')),
                    ),
                  ],
                );
              }
              return _NegarBody(product: p, reviewsAsync: reviews);
            },
          ),
        ),
      ),
    );
  }
}

class _NegarBody extends ConsumerStatefulWidget {
  const _NegarBody({required this.product, required this.reviewsAsync});
  final Product product;
  final AsyncValue<List<ProductReview>> reviewsAsync;

  @override
  ConsumerState<_NegarBody> createState() => _NegarBodyState();
}

class _NegarBodyState extends ConsumerState<_NegarBody> {
  int _galleryIndex = 0;
  bool _shortExpanded = false;
  final _pageCtrl = PageController();
  final _listCtrl = ScrollController();
  final _reviewsTileKey = GlobalKey();
  final _qnaTileKey = GlobalKey();
  final _reviewsTileCtrl = ExpansibleController();
  final _qnaTileCtrl = ExpansibleController();
  final Map<String, String> _selectedAttrs = {};

  Map<String, dynamic>? _matchedVariation(Product p) {
    for (final v in p.variations.whereType<Map>()) {
      final attrs = v['attributes'];
      if (attrs is! Map || attrs.isEmpty) continue;
      if (attrs.entries.every(
        (e) => _selectedAttrs['${e.key}'] == '${e.value}',
      )) {
        return Map<String, dynamic>.from(v);
      }
    }
    return null;
  }

  int _variationIdOf(Map<String, dynamic> v) => v['id'] is num
      ? (v['id'] as num).toInt()
      : int.tryParse('${v['id'] ?? ''}') ?? 0;

  String _variationPriceRaw(Map<String, dynamic> v) {
    final sale = '${v['sale_price'] ?? ''}';
    if (sale.isNotEmpty) return sale;
    final price = '${v['price'] ?? ''}';
    return price.isNotEmpty ? price : '${v['regular_price'] ?? ''}';
  }

  bool _variationInStock(Map<String, dynamic> v) {
    final status = '${v['stock_status'] ?? ''}';
    if (status.isNotEmpty) return status != 'outofstock';
    return _variationStockQty(v) > 0;
  }

  int _variationStockQty(Map<String, dynamic> v) {
    final q = v['stock_quantity'];
    return q is num ? q.toInt() : int.tryParse('$q') ?? 0;
  }

  void _selectVariantAttr(String key, String value) {
    setState(() {
      if (_selectedAttrs[key] == value) {
        _selectedAttrs.remove(key);
      } else {
        _selectedAttrs[key] = value;
      }
    });
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _listCtrl.dispose();
    _reviewsTileCtrl.dispose();
    _qnaTileCtrl.dispose();
    super.dispose();
  }

  Future<void> _addToCart(Product p) async {
    final matched = _matchedVariation(p);
    final variationId = matched == null ? 0 : _variationIdOf(matched);
    final alreadyInCart = ref
        .read(cartProvider)
        .items
        .any((i) => i.productId == p.id && i.variationId == variationId);
    try {
      await ref
          .read(cartProvider.notifier)
          .add(
            p,
            variationId: variationId,
            variation: matched == null
                ? null
                : Map<String, dynamic>.from(matched['attributes'] as Map),
            priceRaw: matched == null ? null : _variationPriceRaw(matched),
          );
    } on AppError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    }
    if (!mounted) return;
    if (alreadyInCart) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Colors.white,
          duration: const Duration(seconds: 3),
          content: Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F5E9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, size: 16, color: Colors.black),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'به سبد اضافه شد',
                    style: TextStyle(
                      color: NegarColors.dark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: NegarColors.brand,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => context.go('/cart'),
                  child: const Text('برو به سبد خرید'),
                ),
              ],
            ),
          ),
        ),
      );
  }

  Future<void> _decrementInCart(Product p) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final matched = _matchedVariation(p);
    final variationId = matched == null ? 0 : _variationIdOf(matched);
    final qty = ref
        .read(cartProvider)
        .items
        .where((i) => i.productId == p.id && i.variationId == variationId)
        .fold<int>(0, (s, i) => s + i.quantity);
    if (qty <= 0) return;
    try {
      await ref
          .read(cartProvider.notifier)
          .setQty(p.id, qty - 1, variationId: variationId);
    } on AppError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  /// Scrolls the page to a tabs-section tile (building it on the way
  /// down the lazy ListView) and expands it.
  Future<void> _scrollToTile(
    GlobalKey key,
    ExpansibleController controller,
  ) async {
    if (!_listCtrl.hasClients) return;
    await _listCtrl.animateTo(
      _listCtrl.position.maxScrollExtent,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
    await WidgetsBinding.instance.endOfFrame;
    final ctx = key.currentContext;
    if (ctx != null && ctx.mounted) {
      await Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: 0.05,
      );
    }
    await WidgetsBinding.instance.endOfFrame;
    try {
      controller.expand();
    } catch (_) {
      // Tile not attached (e.g. disposed mid-scroll); nothing to expand.
    }
    // Expanding grows the content below the header, so reveal it again
    // to bring the header to the top of the viewport.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final ctx2 = key.currentContext;
    if (ctx2 != null && ctx2.mounted) {
      await Scrollable.ensureVisible(
        ctx2,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: 0.05,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final matchedVariation = _matchedVariation(p);
    DateTime? variationSaleDate(String field, DateTime? productDate) {
      final value = matchedVariation?[field];
      if (value is String && value.isNotEmpty) {
        return DateTime.tryParse(value) ?? productDate;
      }
      return productDate;
    }

    final saleStartsAt =
        variationSaleDate('date_on_sale_from', p.saleStartsAt);
    final saleEndsAt = variationSaleDate('date_on_sale_to', p.saleEndsAt);
    final isOnSale = p.onSale || matchedVariation?['on_sale'] == true;
    final selVariationId = matchedVariation == null
        ? 0
        : _variationIdOf(matchedVariation);
    final cartQty = ref
        .watch(cartProvider)
        .items
        .where((i) => i.productId == p.id && i.variationId == selVariationId)
        .fold<int>(0, (s, i) => s + i.quantity);
    final selInStock = matchedVariation == null
        ? p.inStock
        : _variationInStock(matchedVariation);
    final selStockQty = matchedVariation == null
        ? p.stockQuantity
        : _variationStockQty(matchedVariation);
    final addEnabled =
        p.variations.isEmpty || (matchedVariation != null && selInStock);
    final gatewaysAsync = ref.watch(gatewaysProvider);
    final paymentGateways = gatewaysAsync.maybeWhen(
      data: (l) => l,
      orElse: () => const [],
    );
    final showPayments = paymentGateways.isNotEmpty || gatewaysAsync.isLoading;
    final terms = ref
        .watch(bootProvider)
        .maybeWhen(
          data: (b) => b.config.terms,
          orElse: () => const TermsConfig(),
        );
    final showTerms = terms.enabled && terms.items.isNotEmpty;
    final favoritesCfg = ref
        .watch(bootProvider)
        .maybeWhen(
          data: (b) => b.config.favorites,
          orElse: () => const FavoritesConfig(),
        );
    final isFavorite = ref.watch(favoritesProvider).contains(p.id);
    final gallery = p.gallery.isNotEmpty ? p.gallery : [p.image];
    final hasGallery = gallery.any((e) => e.isNotEmpty);
    final discount = negarDiscountPercent(
      p.regularPrice.isNotEmpty ? p.regularPrice : p.price,
      p.salePrice.isNotEmpty ? p.salePrice : p.price,
    );
    final currency = ref
        .watch(bootProvider)
        .maybeWhen(data: (b) => b.store.currencySymbol, orElse: () => 'تومان');
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;

    return Stack(
      children: [
        ListView(
          controller: _listCtrl,
          padding: EdgeInsets.fromLTRB(12, 12, 12, p.inStock ? 96 : 24),
          children: [
            if (isOnSale || saleStartsAt != null || saleEndsAt != null) ...[
              _SaleTimerBanner(
                startsAt: saleStartsAt,
                endsAt: saleEndsAt,
                discount: discount,
              ),
              const SizedBox(height: 12),
            ],
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 11,
                    child: _GalleryCard(
                      gallery: gallery,
                      hasGallery: hasGallery,
                      index: _galleryIndex,
                      onChanged: (i) => setState(() => _galleryIndex = i),
                      controller: _pageCtrl,
                      liked: isFavorite,
                      showFavorite: favoritesCfg.enabled,
                      onLike: () =>
                          ref.read(favoritesProvider.notifier).toggle(p.id),
                      hasVideo: p.videoUrl.isNotEmpty,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 13,
                    child: Column(
                      children: [
                        _TitleBox(
                          product: p,
                          onReviewsTap: () =>
                              _scrollToTile(_reviewsTileKey, _reviewsTileCtrl),
                          onQnaTap: () =>
                              _scrollToTile(_qnaTileKey, _qnaTileCtrl),
                        ),
                        if (p.variations.isNotEmpty || p.colors.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _VariantsBox(
                            product: p,
                            selected: _selectedAttrs,
                            onSelect: _selectVariantAttr,
                          ),
                        ],
                        if (p.intro.isNotEmpty || p.usage.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _IntroBox(product: p),
                        ],
                        if (p.attributes.isNotEmpty || p.sku.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _TechSpecsBox(product: p),
                        ],
                        if (p.vendorName.isNotEmpty || p.salesCount > 0) ...[
                          const SizedBox(height: 12),
                          _SellerBox(product: p),
                        ],
                        if (p.services.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _ServicesBox(product: p),
                        ],
                        if (showPayments) ...[
                          const SizedBox(height: 12),
                          _PaymentMethodsBox(gateways: gatewaysAsync),
                        ],
                        if (showTerms) ...[
                          const SizedBox(height: 12),
                          _TermsBox(config: terms),
                        ],
                        const SizedBox(height: 12),
                        _CartBox(
                          product: p,
                          compact: false,
                          effectiveInStock: selInStock,
                          effectiveStockQuantity: selStockQty,
                        ),
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              _GalleryCard(
                gallery: gallery,
                hasGallery: hasGallery,
                index: _galleryIndex,
                onChanged: (i) => setState(() => _galleryIndex = i),
                controller: _pageCtrl,
                liked: isFavorite,
                showFavorite: favoritesCfg.enabled,
                onLike: () => ref.read(favoritesProvider.notifier).toggle(p.id),
                hasVideo: p.videoUrl.isNotEmpty,
              ),
              const SizedBox(height: 12),
              _TitleBox(
                product: p,
                onReviewsTap: () =>
                    _scrollToTile(_reviewsTileKey, _reviewsTileCtrl),
                onQnaTap: () => _scrollToTile(_qnaTileKey, _qnaTileCtrl),
              ),
              if (p.variations.isNotEmpty || p.colors.isNotEmpty) ...[
                const SizedBox(height: 12),
                _VariantsBox(
                  product: p,
                  selected: _selectedAttrs,
                  onSelect: _selectVariantAttr,
                ),
              ],
              if (p.intro.isNotEmpty || p.usage.isNotEmpty) ...[
                const SizedBox(height: 12),
                _IntroBox(product: p),
              ],
              if (p.attributes.isNotEmpty || p.sku.isNotEmpty) ...[
                const SizedBox(height: 12),
                _TechSpecsBox(product: p),
              ],
              if (p.vendorName.isNotEmpty || p.salesCount > 0) ...[
                const SizedBox(height: 12),
                _SellerBox(product: p),
              ],
              if (p.services.isNotEmpty) ...[
                const SizedBox(height: 12),
                _ServicesBox(product: p),
              ],
              if (showPayments) ...[
                const SizedBox(height: 12),
                _PaymentMethodsBox(gateways: gatewaysAsync),
              ],
              if (showTerms) ...[
                const SizedBox(height: 12),
                _TermsBox(config: terms),
              ],
              const SizedBox(height: 12),
              _CartBox(
                product: p,
                compact: false,
                effectiveInStock: selInStock,
                effectiveStockQuantity: selStockQty,
              ),
            ],
            const SizedBox(height: 12),
            const _FeaturesStrip(),
            if (p.shortDescription.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              _ShortDescription(
                html: p.shortDescription,
                expanded: _shortExpanded,
                onToggle: () =>
                    setState(() => _shortExpanded = !_shortExpanded),
              ),
            ],
            const SizedBox(height: 12),
            _TabsSection(
              product: p,
              reviewsAsync: widget.reviewsAsync,
              productId: p.id,
              reviewsTileKey: _reviewsTileKey,
              qnaTileKey: _qnaTileKey,
              reviewsTileController: _reviewsTileCtrl,
              qnaTileController: _qnaTileCtrl,
            ),
            if (p.relatedIds.isNotEmpty) ...[
              const SizedBox(height: 12),
              _RelatedSection(ids: p.relatedIds),
            ],
          ],
        ),
        if (p.inStock)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _StickyBuyBar(
              product: p,
              currency: currency,
              onAdd: () => _addToCart(p),
              onRemove: () => _decrementInCart(p),
              qtyInCart: cartQty,
              priceOverride: matchedVariation == null
                  ? null
                  : _variationPriceRaw(matchedVariation),
              regularPriceOverride: matchedVariation == null
                  ? null
                  : '${matchedVariation['regular_price'] ?? ''}',
              addEnabled: addEnabled,
            ),
          ),
      ],
    );
  }
}

// ─── Gallery column (.product-single-gallery-column) ─────────────────────────

const _saleTimerGradient = LinearGradient(
  begin: Alignment.topRight,
  end: Alignment.bottomLeft,
  colors: [Color(0xFFD22C4E), Color(0xFFD22C4E)],
);

class _SaleTimerBanner extends StatelessWidget {
  const _SaleTimerBanner({
    required this.startsAt,
    required this.endsAt,
    required this.discount,
  });

  final DateTime? startsAt;
  final DateTime? endsAt;
  final int? discount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: _saleTimerGradient,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt, size: 20, color: NegarColors.sale),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SvgPicture.asset(
                    'assets/images/shegeftangiz.svg',
                    key: const ValueKey('sale-banner-title'),
                    width: 116,
                    height: 22,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              if (discount != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: const BoxDecoration(
                    color: NegarColors.sale,
                    borderRadius: BorderRadius.all(Radius.circular(999)),
                  ),
                  child: Text(
                    '٪$discount تخفیف',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _SaleCountdown(
            startsAt: startsAt,
            endsAt: endsAt,
          ),
        ],
      ),
    );
  }
}

class _GalleryCard extends StatelessWidget {
  const _GalleryCard({
    required this.gallery,
    required this.hasGallery,
    required this.index,
    required this.onChanged,
    required this.controller,
    required this.liked,
    required this.onLike,
    required this.hasVideo,
    this.showFavorite = true,
  });
  final List<String> gallery;
  final bool hasGallery;
  final int index;
  final ValueChanged<int> onChanged;
  final PageController controller;
  final bool liked;
  final VoidCallback onLike;
  final bool hasVideo;
  final bool showFavorite;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                height: 300,
                decoration: BoxDecoration(
                  color: NegarColors.galleryBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: !hasGallery
                    ? const Center(
                        child: Icon(
                          Icons.image_outlined,
                          size: 64,
                          color: Colors.black,
                        ),
                      )
                    : PageView.builder(
                        controller: controller,
                        itemCount: gallery.length,
                        onPageChanged: onChanged,
                        itemBuilder: (_, i) => Padding(
                          padding: const EdgeInsets.all(4),
                          child: DemoImage(url: gallery[i], borderRadius: 12),
                        ),
                      ),
              ),
              // .product-single-actions-column — vertical tools
              Positioned(
                top: 8,
                left: 8,
                child: Column(
                  children: [
                    if (showFavorite)
                      _ToolBtn(
                        icon: liked ? Icons.favorite : Icons.favorite_border,
                        color: liked ? NegarColors.sale : null,
                        tooltip: 'علاقه‌مندی',
                        onTap: onLike,
                      ),
                    _ToolBtn(icon: Icons.share_outlined, tooltip: 'اشتراک'),
                    _ToolBtn(
                      icon: Icons.compare_arrows_outlined,
                      tooltip: 'مقایسه',
                    ),
                    _ToolBtn(
                      icon: Icons.notifications_outlined,
                      tooltip: 'خبرم کن',
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // .woocommerce-product-gallery__navigation — thumbnails
          if (gallery.length > 1)
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                reverse: true,
                itemCount: gallery.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final selected = i == (index % gallery.length);
                  return GestureDetector(
                    onTap: () {
                      controller.animateToPage(
                        i,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      );
                      onChanged(i);
                    },
                    child: Container(
                      width: 64,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? NegarColors.brand
                              : NegarColors.cardBorder,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: DemoImage(url: gallery[i], borderRadius: 0),
                      ),
                    ),
                  );
                },
              ),
            ),
          if (hasVideo || gallery.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  if (hasVideo)
                    const Chip(
                      avatar: Icon(Icons.play_circle_outline, size: 16),
                      label: Text('ویدیو', style: TextStyle(fontSize: 12)),
                    ),
                  if (hasVideo && gallery.length > 1) const SizedBox(width: 8),
                  if (gallery.length > 1)
                    Text(
                      '${gallery.length} تصویر — برای مشاهده همه بکشید',
                      style: const TextStyle(
                        fontSize: 11,
                        color: NegarColors.muted,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SaleCountdown extends StatefulWidget {
  const _SaleCountdown({this.startsAt, this.endsAt});

  final DateTime? startsAt;
  final DateTime? endsAt;

  @override
  State<_SaleCountdown> createState() => _SaleCountdownState();
}

class _SaleCountdownState extends State<_SaleCountdown> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final startsAt = widget.startsAt?.toLocal();
    final endsAt = widget.endsAt?.toLocal();
    final upcoming = startsAt != null && startsAt.isAfter(_now);
    final deadline = upcoming ? startsAt : endsAt;
    if (deadline == null) {
      return const SizedBox.shrink();
    }
    if (!deadline.isAfter(_now)) {
      return const Text(
        'پیشنهاد ویژه به پایان رسیده',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white70,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    final remaining = deadline.difference(_now);
    final units = <(String, String)>[];
    if (remaining.inDays > 0) {
      units.add((remaining.inDays.toString().padLeft(2, '0'), 'روز'));
    }
    units
      ..add((
        (remaining.inDays > 0
                ? remaining.inHours.remainder(24)
                : remaining.inHours)
            .toString()
            .padLeft(2, '0'),
        'ساعت',
      ))
      ..add((remaining.inMinutes.remainder(60).toString().padLeft(2, '0'), 'دقیقه'))
      ..add((remaining.inSeconds.remainder(60).toString().padLeft(2, '0'), 'ثانیه'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (upcoming) ...[
          const Text(
            'شروع در',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              for (var index = 0; index < units.length; index++) ...[
                if (index > 0)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      ':',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                Expanded(
                  child: _FlipTimeUnit(
                    value: toPersianDigits(units[index].$1),
                    label: units[index].$2,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FlipTimeUnit extends StatelessWidget {
  const _FlipTimeUnit({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            for (final digit in value.split(''))
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _FlipDigit(digit: digit),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _FlipDigit extends StatelessWidget {
  const _FlipDigit({required this.digit});

  final String digit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(decoration: BoxDecoration(gradient: _saleTimerGradient)),
            const Align(
              alignment: Alignment.center,
              child: SizedBox(
                height: 1,
                child: ColoredBox(color: Color(0xFF9D1F39)),
              ),
            ),
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) => ClipRect(
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Text(
                  digit,
                  key: ValueKey(digit),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolBtn extends StatelessWidget {
  const _ToolBtn({required this.icon, this.tooltip, this.onTap, this.color});
  final IconData icon;
  final String? tooltip;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap:
              onTap ??
              () => ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(tooltip ?? 'به‌زودی'))),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 18, color: Colors.black),
          ),
        ),
      ),
    );
  }
}

// ─── Title box (.product-title-wrapper) ──────────────────────────────────────

class _TitleBox extends StatelessWidget {
  const _TitleBox({required this.product, this.onReviewsTap, this.onQnaTap});
  final Product product;
  final VoidCallback? onReviewsTap;
  final VoidCallback? onQnaTap;

  @override
  Widget build(BuildContext context) {
    final cats = product.categoryNames;
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Breadcrumb: خانه / دسته‌ها / نام محصول (last = current page).
          // Category crumbs tap through to their category page.
          Builder(
            builder: (context) {
              const sep = Icon(
                Icons.chevron_right,
                size: 14,
                color: Colors.black,
              );
              Widget crumb(
                String label, {
                VoidCallback? onTap,
                bool isCurrent = false,
              }) {
                final text = Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.normal,
                    color: isCurrent ? NegarColors.dark : NegarColors.muted,
                  ),
                );
                return InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: text,
                  ),
                );
              }

              final crumbs = <Widget>[
                InkWell(
                  onTap: () => context.go('/home'),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.home_outlined,
                          size: 16,
                          color: Colors.black,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'خانه',
                          style: TextStyle(
                            fontSize: 12,
                            color: NegarColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ];
              final shownCats = cats.take(3).toList();
              for (var i = 0; i < shownCats.length; i++) {
                final cid = i < product.categoryIds.length
                    ? product.categoryIds[i]
                    : 0;
                crumbs.add(sep);
                crumbs.add(
                  crumb(
                    shownCats[i],
                    onTap: cid > 0
                        ? () => context.push(
                            '/category/$cid',
                            extra: shownCats[i],
                          )
                        : null,
                  ),
                );
              }
              crumbs.add(sep);
              crumbs.add(crumb(product.name, isCurrent: true));
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(mainAxisSize: MainAxisSize.min, children: crumbs),
              );
            },
          ),
          if (product.brand.isNotEmpty) ...[
            const SizedBox(height: 8),
            // .product-single-taxonomies — brand
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: NegarColors.brandSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    product.brand,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: NegarColors.brandDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            product.name,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              height: 1.6,
            ),
          ),
          if (product.subtitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              product.subtitle,
              style: const TextStyle(
                fontSize: 13,
                color: NegarColors.muted,
                height: 1.7,
              ),
            ),
          ],
          // .product-ribbons
          if (product.ribbons.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: product.ribbons
                  .map(
                    (r) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: NegarColors.dark,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${r['title'] ?? 'ویژه'}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ] else if (product.onSale) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: NegarColors.sale.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: NegarColors.sale.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Text(
                    'فروش ویژه',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: NegarColors.sale,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: NegarColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'گارانتی اصالت',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF047857),
                    ),
                  ),
                ),
              ],
            ),
          ],
          // Rating / reviews / Q&A meta (formerly its own box below).
          const SizedBox(height: 10),
          const Divider(height: 1, color: NegarColors.cardBorder),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.star, size: 18, color: NegarColors.star),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  product.rating > 0
                      ? '${product.rating} (امتیاز ${product.ratingCount} کاربر)'
                      : 'بدون امتیاز',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onReviewsTap,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline,
                        size: 16,
                        color: Colors.black,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        product.ratingCount > 0
                            ? '${product.ratingCount} دیدگاه'
                            : 'دیدگاه‌ها',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: NegarColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onQnaTap,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.help_outline, size: 16, color: Colors.black),
                      SizedBox(width: 4),
                      Text(
                        'پرسش و پاسخ',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: NegarColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Product introduction + how-to-use (below the title box) ─────────────────

// ─── Color / variable-feature selectors (below the title box) ────────────────

class _VariantsBox extends StatelessWidget {
  const _VariantsBox({
    required this.product,
    required this.selected,
    required this.onSelect,
  });
  final Product product;
  final Map<String, String> selected;
  final void Function(String key, String value) onSelect;

  String _labelFor(String key) {
    final attr = product.attributes[key];
    if (attr is Map && '${attr['name'] ?? ''}'.trim().isNotEmpty) {
      return '${attr['name']}';
    }
    final clean = key.replaceFirst('attribute_', '').replaceAll('_', ' ');
    return switch (clean) {
      'color' => 'رنگ',
      'size' => 'سایز',
      _ => clean,
    };
  }

  bool _isColorKey(String key) {
    final k = key.toLowerCase();
    return k.contains('color') ||
        k.contains('colour') ||
        k == 'pa_color' ||
        _labelFor(key).contains('رنگ');
  }

  Widget _groupSection(
    String key,
    List<String> values, {
    bool swatches = false,
  }) {
    final label = key == '_color' ? 'رنگ' : _labelFor(key);
    final sel = selected[key];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            if (sel != null && key != '_color') ...[
              const SizedBox(width: 4),
              Text(
                ': $sel',
                style: const TextStyle(fontSize: 12, color: NegarColors.muted),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        if (swatches)
          Row(
            children: [
              for (var i = 0; i < values.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                _swatch(key, values[i]),
              ],
            ],
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final v in values)
                InkWell(
                  onTap: () => onSelect(key, v),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected[key] == v
                          ? NegarColors.brand
                          : NegarColors.chipBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      v,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected[key] == v
                            ? Colors.white
                            : NegarColors.dark,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _swatch(String key, String value) {
    final isSel = selected[key] == value;
    final color =
        colorFromHex(productColorHexOf(value) ?? '') ?? Colors.grey.shade300;
    return InkWell(
      onTap: () => onSelect(key, value),
      customBorder: const CircleBorder(),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSel ? NegarColors.brand : Colors.black12,
            width: isSel ? 2.5 : 1,
          ),
        ),
        child: isSel ? Icon(Icons.check, size: 18, color: Colors.black) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<String>>{};
    for (final v in product.variations.whereType<Map>()) {
      final attrs = v['attributes'];
      if (attrs is! Map) continue;
      attrs.forEach((k, val) {
        final values = groups.putIfAbsent('$k', () => []);
        final value = '$val';
        if (!values.contains(value)) values.add(value);
      });
    }

    final sections = <Widget>[];
    final hasColorGroup = groups.keys.any(_isColorKey);
    if (!hasColorGroup && product.colors.isNotEmpty) {
      sections.add(_groupSection('_color', product.colors, swatches: true));
    }
    for (final entry in groups.entries) {
      sections.add(
        _groupSection(entry.key, entry.value, swatches: _isColorKey(entry.key)),
      );
    }

    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.tune_outlined, size: 18, color: Colors.black),
              SizedBox(width: 6),
              Text(
                'رنگ‌بندی و ویژگی‌ها',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          for (var i = 0; i < sections.length; i++) ...[
            const SizedBox(height: 12),
            sections[i],
          ],
        ],
      ),
    );
  }
}

class _IntroBox extends StatelessWidget {
  const _IntroBox({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final intro = negarStripHtml(product.intro);
    final usage = negarStripHtml(product.usage);
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.article_outlined, size: 18, color: Colors.black),
              SizedBox(width: 6),
              Text(
                'معرفی کالا',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (intro.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(intro, style: const TextStyle(fontSize: 13.5, height: 1.9)),
          ],
          if (intro.isNotEmpty && usage.isNotEmpty)
            const Divider(height: 20, thickness: 0.5),
          if (usage.isNotEmpty) ...[
            const Row(
              children: [
                Icon(Icons.menu_book_outlined, size: 16, color: Colors.black),
                SizedBox(width: 6),
                Text(
                  'روش استفاده',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              usage,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.9,
                color: NegarColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Technical specs + seller info (below the title box) ────────────────────

class _TechSpecsBox extends StatelessWidget {
  const _TechSpecsBox({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.list_alt_outlined, size: 18, color: Colors.black),
              SizedBox(width: 6),
              Text(
                'مشخصات کالا',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (p.sku.isNotEmpty)
            _MetaRow(icon: Icons.tag_outlined, title: 'کد کالا:', value: p.sku),
          for (final e in p.attributes.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(
                      e.key,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: NegarColors.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${e.value}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SellerBox extends StatelessWidget {
  const _SellerBox({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.store_outlined, size: 18, color: Colors.black),
              SizedBox(width: 6),
              Text(
                'اطلاعات فروشنده',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (p.vendorName.isNotEmpty)
            _MetaRow(
              icon: Icons.store_outlined,
              title: 'فروشنده:',
              value: p.vendorName,
            ),
          if (p.salesCount > 0)
            _MetaRow(
              icon: Icons.trending_up_outlined,
              title: '',
              value: '${p.salesCount > 50 ? '+50' : p.salesCount} فروش موفق',
              valueColor: NegarColors.muted,
            ),
        ],
      ),
    );
  }
}

// ─── Quantity stepper shown once the product is in the cart ─────────────────

// ─── Terms & conditions (below payment methods; WP-configurable) ────────────

class _TermsBox extends StatelessWidget {
  const _TermsBox({required this.config});
  final TermsConfig config;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.policy_outlined, size: 18, color: Colors.black),
              const SizedBox(width: 6),
              Text(
                config.displayTitle,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < config.items.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(top: 7),
                  decoration: const BoxDecoration(
                    color: NegarColors.brand,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    config.items[i],
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: NegarColors.dark,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Product services (below seller info; WP product meta) ───────────────────

class _ServicesBox extends StatelessWidget {
  const _ServicesBox({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.home_repair_service_outlined,
                size: 18,
                color: Colors.black,
              ),
              SizedBox(width: 6),
              Text(
                'خدمات کالا',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < product.services.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: Colors.black,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.services[i].title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (product.services[i].description.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          product.services[i].description,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: NegarColors.muted,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Payment methods (below seller info) ─────────────────────────────────────

class _PaymentMethodsBox extends StatelessWidget {
  const _PaymentMethodsBox({required this.gateways});
  final AsyncValue<List<PaymentGateway>> gateways;

  static IconData _iconFor(String id) => switch (id) {
    'cod' => Icons.point_of_sale_outlined,
    'bacs' => Icons.credit_card_outlined,
    'cheque' => Icons.description_outlined,
    _ => Icons.payments_outlined,
  };

  static String _descriptionFor(PaymentGateway g) {
    if (g.description.isNotEmpty) return g.description;
    return switch (g.id) {
      'cod' => 'پرداخت هنگام تحویل کالا',
      'bacs' => 'واریز کارت به کارت پس از ثبت سفارش',
      'cheque' => 'پرداخت با چک',
      _ => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.payments_outlined, size: 18, color: Colors.black),
              SizedBox(width: 6),
              Text(
                'روش پرداخت',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          gateways.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => const SizedBox.shrink(),
            data: (list) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(_iconFor(list[i].id), size: 20, color: Colors.black),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              list[i].title.isNotEmpty
                                  ? list[i].title
                                  : list[i].id,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (_descriptionFor(list[i]).isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                _descriptionFor(list[i]),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: NegarColors.muted,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartStepper extends StatelessWidget {
  const _CartStepper({
    required this.qty,
    required this.onAdd,
    required this.onRemove,
  });
  final int qty;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: NegarColors.brandSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NegarColors.cardBorder),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'کم کردن',
            icon: const Icon(Icons.remove, color: Colors.black),
            iconSize: 20,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            onPressed: onRemove,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$qty',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: NegarColors.dark,
                  ),
                ),
                const Text(
                  'عدد در سبد',
                  style: TextStyle(fontSize: 10, color: NegarColors.muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'افزودن',
            icon: const Icon(Icons.add, color: Colors.black),
            iconSize: 20,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

// ─── Cart box (.product-cart-box) ────────────────────────────────────────────

class _CartBox extends StatelessWidget {
  const _CartBox({
    required this.product,
    this.compact = false,
    this.effectiveInStock,
    this.effectiveStockQuantity,
  });
  final Product product;
  final bool compact;
  final bool? effectiveInStock;
  final int? effectiveStockQuantity;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final effInStock = effectiveInStock ?? p.inStock;
    final effStockQty = effectiveStockQuantity ?? p.stockQuantity;
    // Price is shown only in the sticky bottom bar, not here.
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      (effInStock ? NegarColors.inStock : NegarColors.outStock)
                          .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      effInStock ? Icons.check_circle : Icons.cancel_outlined,
                      size: 14,
                      color: effInStock
                          ? NegarColors.inStock
                          : NegarColors.outStock,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      effInStock ? 'موجود' : 'ناموجود',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: effInStock
                            ? NegarColors.inStock
                            : NegarColors.outStock,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (effInStock && effStockQty == 1) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: NegarColors.sale.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.warning_amber_outlined,
                    size: 18,
                    color: Colors.black,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'فقط ۱ عدد باقی مانده است',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: NegarColors.sale,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // No add-to-cart button here: buying happens only from the
          // sticky bottom bar.
          if (p.clubPoints > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.monetization_on_outlined,
                  size: 16,
                  color: Colors.black,
                ),
                const SizedBox(width: 6),
                Text(
                  '${p.clubPoints} امتیاز کلاب',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ],
            ),
          ],
          if (p.shippingTime.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: NegarColors.light,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_shipping_outlined,
                    size: 20,
                    color: Colors.black,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.shippingTime,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          'زمان آماده‌سازی و ارسال محصول',
                          style: TextStyle(
                            fontSize: 11,
                            color: NegarColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: NegarColors.light,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    size: 20,
                    color: Colors.black,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'آماده ارسال',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'زمان آماده‌سازی و ارسال محصول',
                          style: TextStyle(
                            fontSize: 11,
                            color: NegarColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!p.inStock)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: NegarColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: NegarColors.danger.withValues(alpha: 0.25),
                ),
              ),
              child: const Text(
                'این کالا فعلاً ناموجود است. با فعال‌سازی «خبرم کن» از شارژ مجدد مطلع شوید.',
                style: TextStyle(fontSize: 12, color: NegarColors.danger),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.title,
    required this.value,
    this.valueColor,
  });
  final IconData icon;
  final String title;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.black),
          const SizedBox(width: 6),
          if (title.isNotEmpty)
            Text(
              title,
              style: const TextStyle(fontSize: 12.5, color: NegarColors.muted),
            ),
          if (title.isNotEmpty) const SizedBox(width: 4),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: valueColor ?? NegarColors.dark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Footer features (.product-footer-features-column) ───────────────────────

class _FeaturesStrip extends StatelessWidget {
  const _FeaturesStrip();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.local_shipping_outlined, 'ارسال سریع'),
      (Icons.headset_mic_outlined, 'پشتیبانی ۷ روز هفته'),
      (Icons.verified_user_outlined, 'پرداخت امن'),
      (Icons.assignment_return_outlined, 'تضمین بازگشت وجه'),
      (Icons.workspace_premium_outlined, 'گارانتی اصالت'),
    ];
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: items
            .map(
              (e) => Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(e.$1, size: 22, color: Colors.black),
                    const SizedBox(height: 4),
                    Text(
                      e.$2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

// ─── Short description (.product-short-description) ──────────────────────────

class _ShortDescription extends StatelessWidget {
  const _ShortDescription({
    required this.html,
    required this.expanded,
    required this.onToggle,
  });
  final String html;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final text = negarStripHtml(html);
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'معرفی کوتاه',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            maxLines: expanded ? null : 3,
            overflow: expanded ? null : TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, height: 1.9),
          ),
          TextButton.icon(
            onPressed: onToggle,
            icon: Icon(
              expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            ),
            label: Text(expanded ? 'بستن' : 'مشاهده بیشتر'),
          ),
        ],
      ),
    );
  }
}

// ─── Tabs (.negarshop-product-tabs accordion) ────────────────────────────────

class _TabsSection extends StatelessWidget {
  const _TabsSection({
    required this.product,
    required this.reviewsAsync,
    required this.productId,
    this.reviewsTileKey,
    this.qnaTileKey,
    this.reviewsTileController,
    this.qnaTileController,
  });
  final Product product;
  final AsyncValue<List<ProductReview>> reviewsAsync;
  final int productId;
  final Key? reviewsTileKey;
  final Key? qnaTileKey;
  final ExpansibleController? reviewsTileController;
  final ExpansibleController? qnaTileController;

  @override
  Widget build(BuildContext context) {
    final desc = negarStripHtml(product.description);
    return Container(
      decoration: negarCardDecoration(),
      // ExpansionTile headers below build ListTiles; without this
      // Material they would paint under the decoration above and
      // trigger the ListTile ink-splash assertion.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            _AccTile(
              title: 'توضیحات محصول',
              icon: Icons.description_outlined,
              initiallyOpen: true,
              child: desc.isEmpty
                  ? const Text(
                      'توضیحی ثبت نشده است.',
                      style: TextStyle(fontSize: 13, color: NegarColors.muted),
                    )
                  : Text(
                      desc,
                      style: const TextStyle(fontSize: 13.5, height: 1.9),
                    ),
            ),
            const Divider(height: 1, color: NegarColors.cardBorder),
            _AccTile(
              tileKey: reviewsTileKey,
              controller: reviewsTileController,
              title: 'نظرات کاربران',
              icon: Icons.rate_review_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  reviewsAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => const Text(
                      'خطا در بارگذاری نظرات',
                      style: TextStyle(color: Colors.grey),
                    ),
                    data: (list) => list.isEmpty
                        ? const Text(
                            'هنوز نظری ثبت نشده',
                            style: TextStyle(color: Colors.grey),
                          )
                        : Column(
                            children: list
                                .map(
                                  (r) => Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      title: Text(
                                        r.reviewer.isNotEmpty
                                            ? r.reviewer
                                            : 'کاربر',
                                      ),
                                      subtitle: Text(r.review),
                                      trailing: Text.rich(
                                        TextSpan(
                                          children: [
                                            const TextSpan(
                                              text: '★ ',
                                              style: TextStyle(
                                                color: NegarColors.star,
                                              ),
                                            ),
                                            TextSpan(text: '${r.rating}'),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.push(
                      '/product/$productId/reviews',
                      extra: product.name,
                    ),
                    icon: const Icon(Icons.rate_review_outlined),
                    label: const Text('مشاهده همه دیدگاه‌ها'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: NegarColors.cardBorder),
            _AccTile(
              tileKey: qnaTileKey,
              controller: qnaTileController,
              title: 'پرسش و پاسخ',
              icon: Icons.help_outline,
              child: Text(
                'پرسش خود را درباره این کالا ثبت کنید تا فروشنده پاسخ دهد.',
                style: TextStyle(fontSize: 13, color: NegarColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccTile extends StatelessWidget {
  const _AccTile({
    required this.title,
    required this.child,
    this.icon,
    this.initiallyOpen = false,
    this.tileKey,
    this.controller,
  });
  final String title;
  final Widget child;
  final IconData? icon;
  final bool initiallyOpen;
  final Key? tileKey;
  final ExpansibleController? controller;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      key: tileKey,
      controller: controller,
      initiallyExpanded: initiallyOpen,
      shape: const Border(),
      collapsedShape: const Border(),
      leading: icon != null ? Icon(icon, color: Colors.black) : null,
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: child,
        ),
      ],
    );
  }
}

// ─── Related (.related.products swiper) ──────────────────────────────────────

class _RelatedSection extends ConsumerWidget {
  const _RelatedSection({required this.ids});
  final List<int> ids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: negarCardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'محصولات مشابه',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 10.0;
              final cardWidth = ids.length <= 3
                  ? (constraints.maxWidth - spacing * (ids.length - 1)) /
                        ids.length
                  : 150.0;
              return SizedBox(
                height: 210,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  itemCount: ids.length,
                  separatorBuilder: (_, _) => const SizedBox(width: spacing),
                  itemBuilder: (_, i) {
                    final id = ids[i];
                    final async = ref.watch(productDetailProvider(id));
                    return SizedBox(
                      width: cardWidth,
                      child: async.when(
                        loading: () => Container(
                          decoration: BoxDecoration(
                            color: NegarColors.light,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (_, _) => const SizedBox.shrink(),
                        data: (p) {
                          if (p == null) {
                            return const SizedBox.shrink();
                          }
                          return GestureDetector(
                            onTap: () => context.push('/product/${p.id}'),
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: NegarColors.cardBorder,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: DemoImage(url: p.image),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    p.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    p.price.isNotEmpty ? p.price : '-',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: p.onSale
                                          ? NegarColors.sale
                                          : NegarColors.dark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─── Sticky mobile buy bar (mirrors sticky .product-cart-box) ───────────────

class _StickyBuyBar extends StatelessWidget {
  const _StickyBuyBar({
    required this.product,
    required this.onAdd,
    this.onRemove,
    this.qtyInCart = 0,
    this.currency = '',
    this.priceOverride,
    this.regularPriceOverride,
    this.addEnabled = true,
  });
  final Product product;
  final VoidCallback onAdd;
  final VoidCallback? onRemove;
  final int qtyInCart;
  final String currency;
  final String? priceOverride;
  final String? regularPriceOverride;
  final bool addEnabled;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final price =
        priceOverride ?? (p.salePrice.isNotEmpty ? p.salePrice : p.price);
    final regPrice = regularPriceOverride ?? p.regularPrice;
    final percent = p.onSale ? negarDiscountPercent(regPrice, price) : null;
    final showOld = p.onSale && regPrice.isNotEmpty && regPrice != price;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: NegarColors.cardBorder)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A1F2937),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        10 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Row(
        children: [
          // The add button takes three quarters; the in-cart stepper is
          // narrower to leave more room for the price.
          Expanded(
            flex: qtyInCart > 0 ? 2 : 3,
            child: qtyInCart > 0
                ? _CartStepper(
                    qty: qtyInCart,
                    onAdd: onAdd,
                    onRemove: onRemove ?? () {},
                  )
                : SizedBox(
                    height: 52,
                    child: StyledButton(
                      label: 'افزودن به سبد خرید',
                      icon: Icons.shopping_cart_outlined,
                      fontSize: 15,
                      onPressed: addEnabled ? onAdd : null,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          // Price quarter on the left: black main price, with the discount
          // badge and faded old price above it.
          Expanded(
            flex: 1,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Discount badge beside the old price (small gap),
                    // above the main price.
                    if (percent != null || showOld)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (percent != null && percent > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: NegarColors.sale,
                                borderRadius: BorderRadius.circular(6),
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
                          if (percent != null && percent > 0 && showOld)
                            const SizedBox(width: 6),
                          if (showOld)
                            Flexible(
                              child: ThinStrikeText(
                                regPrice,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                        ],
                      ),
                    if (percent != null || showOld) const SizedBox(height: 3),
                    Text(
                      price.isEmpty
                          ? '-'
                          : (currency.isEmpty ? price : '$currency $price'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
