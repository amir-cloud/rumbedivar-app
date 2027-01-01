import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/demo_config.dart';
import '../models/landing.dart';
import '../models/product.dart';
import '../providers/app_providers.dart';
import '../theme/negarshop_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/blog_section.dart';
import '../widgets/category_avatar_slider.dart';
import '../widgets/home_section_slider.dart';
import '../widgets/home_slider.dart';
import '../widgets/search_hint.dart';
import '../widgets/special_offers_slider.dart';
import '../widgets/home_styles/home_content.dart';
import '../widgets/home_styles/home_style.dart';
import '../widgets/home_styles/home_style_homes.dart';
import '../widgets/home_styles/home_style_switcher.dart';
import '../widgets/input_styles/input_style.dart';
import '../widgets/loyalty_club_button.dart';
import '../widgets/notifications_bell.dart';
import '../widgets/input_styles/styled_field.dart';

/// Home / Landing (Issue #2 Step 2).
/// Driven by GET /landing + GET /store + GET /config - no app change needed
/// when WP Landing settings change. Preserves discreet entry + app-privacy.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _homeSearch = TextEditingController();

  @override
  void dispose() {
    _homeSearch.dispose();
    super.dispose();
  }

  void _submitHomeSearch() {
    final q = _homeSearch.text.trim();
    if (q.isEmpty) {
      context.push('/search');
    } else {
      context.push('/search?q=${Uri.encodeQueryComponent(q)}');
    }
  }

  Widget _homeSearchField(InputStyle style) {
    final styled = style != InputStyle.current;
    final clearButton = _homeSearch.text.isEmpty
        ? null
        : IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _homeSearch.clear();
              setState(() {});
            },
          );
    // No hintText here: the rich hint widget below carries the placeholder
    // (hint + hintText cannot both be set).
    final InputDecoration decoration = styled
        ? StyledField.decoration(
            style,
            icon: Icons.search,
            suffix: clearButton,
          )
        : InputDecoration(
            prefixIcon: IconButton(
              icon: const Icon(Icons.search),
              onPressed: _submitHomeSearch,
            ),
            suffixIcon: clearButton,
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            isDense: true,
          );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: StyledField.wrap(
        style,
        TextField(
          controller: _homeSearch,
          textInputAction: TextInputAction.search,
          style: styled ? StyledField.textStyle(style) : null,
          cursorColor: styled ? StyledField.cursorColor(style) : null,
          decoration: decoration.copyWith(
            hint: Builder(
              builder: (context) => buildSearchHint(context, decoration,
                  highlightBrand: false),
            ),
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submitHomeSearch(),
        ),
      ),
    );
  }

  Future<void> _openSlide(HomeSlide slide) => _openOuterLink(slide.target);

  Future<void> _openOuterLink(String raw) async {
    final target = resolveSlideLink(HomeSlide(url: raw));
    switch (target.kind) {
      case SlideLinkKind.none:
        return;
      case SlideLinkKind.internal:
        context.push(target.value);
        return;
      case SlideLinkKind.external:
        final uri = Uri.tryParse(target.value);
        if (uri == null) return;
        var opened = false;
        try {
          opened =
              await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (_) {
          opened = false;
        }
        if (!mounted || opened) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لینک قابل باز شدن نیست',
                textDirection: TextDirection.rtl),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final boot = ref.watch(bootProvider);
    final inputStyle = kDemoMode
        ? ref.watch(inputStyleProvider)
        : InputStyleX.fromName(boot.maybeWhen(
            data: (b) => b.config.appearance.inputStyle,
            orElse: () => null,
          ));
    final homeBackground = parseHexColor(boot.maybeWhen(
          data: (b) => b.config.appearance.homeBackgroundColor,
          orElse: () => null,
        )) ??
        Theme.of(context).scaffoldBackgroundColor;
    Widget withHomeGutter(Widget child) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: child,
        );
    // Sticky header: search + notifications stay pinned while the
    // body below scrolls. Colors are static (see scrolledUnderElevation
    // in main.dart) — neither bar changes tint on scroll.
    return ColoredBox(
      color: homeBackground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        Container(
          key: const ValueKey('homeStickyHeader'),
          decoration: BoxDecoration(
            color: homeBackground,
            // Gap below the search box so scrolled content does not
            // stick flush against it.
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context)
                    .colorScheme
                    .outlineVariant
                    .withValues(alpha: 0.6),
              ),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            children: [
              Expanded(child: _homeSearchField(inputStyle)),
              const SizedBox(width: 8),
              if (ref
                      .watch(bootProvider)
                      .maybeWhen(
                        data: (b) =>
                            b.config.loyalty.enabled &&
                            b.config.loyalty.showHomeIcon,
                        orElse: () => true,
                      )) ...[
                LoyaltyClubButton(
                  tooltip: boot.maybeWhen(
                    data: (b) => b.config.loyalty.displayTitle,
                    orElse: () => 'باشگاه مشتریان',
                  ),
                  borderColor: StyledField.borderColor(
                    inputStyle,
                    Theme.of(context).colorScheme,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              NotificationsBell(
                borderColor: StyledField.borderColor(
                  inputStyle,
                  Theme.of(context).colorScheme,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(bootProvider);
              ref.invalidate(meProvider);
              ref.invalidate(saleProductsProvider);
              ref.invalidate(notificationsProvider);
              ref.invalidate(loyaltyProvider);
              ref.invalidate(blogPostsProvider);
              await ref.read(bootProvider.future);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
            boot.when(
              loading: () => withHomeGutter(
                const Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => withHomeGutter(Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'فروشگاه موقتاً در دسترس نیست',
                      textDirection: TextDirection.rtl,
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => ref.invalidate(bootProvider),
                      child: const Text('تلاش مجدد'),
                    ),
                  ],
                ),
              )),
              data: (b) {
                // Demo builds: live switcher wins. Real builds: the home
                // style chosen on the server (GET /config appearance).
                final style = kDemoMode
                    ? ref.watch(homeStyleProvider)
                    : HomeStyleX.fromName(b.config.appearance.homeStyle);
                final Widget body = style != HomeStyle.current
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (kDemoMode) ...[
                            const HomeStyleSwitcher(),
                            const SizedBox(height: 8),
                            Consumer(builder: (context, ref, _) {
                              final d = ref.watch(discountProvider(248000));
                              return d.maybeWhen(
                                data: (v) => (v == null || v.label.isEmpty)
                                    ? const SizedBox.shrink()
                                    : _discountPill(v.label),
                                orElse: () => const SizedBox.shrink(),
                              );
                            }),
                          ],
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            child: HomeStyleBody(
                              key: ValueKey(style),
                              content: HomeContent.fromLanding(b.landing),
                              style: style,
                            ),
                          ),
                        ],
                      )
                    : _landingBody(b.landing, b.store.currencySymbol);
                final homeBody = style == HomeStyle.current
                    ? body
                    : withHomeGutter(body);
                final slides = b.landing.showSlider
                    ? b.landing.sliderSlides
                    : const <HomeSlide>[];
                // Page-builder sections (WP order = page order).
                final sections = b.landing.homeSections
                    .where((s) =>
                        s.enabled &&
                        (s.isBanner
                            ? s.hasImage
                            : s.isCategories
                                ? s.categories.isNotEmpty
                                : s.hasProducts))
                    .toList();
                if (slides.isEmpty && sections.isEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      homeBody,
                      withHomeGutter(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 16),
                            BlogSection(
                                onPostTap: (id) => context.push('/blog/$id')),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    withHomeGutter(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (slides.isNotEmpty) ...[
                            HomeSlider(slides: slides, onTap: _openSlide),
                            const SizedBox(height: 16),
                          ],
                          for (final section in sections) ...[
                            if (section.isBanner)
                              AdBanner(
                                image: section.image,
                                onTap: section.hasLink
                                    ? () => _openOuterLink(section.target)
                                    : null,
                              )
                            else if (section.isCategories)
                              CategoryAvatarSlider(
                                title: section.title,
                                categories: section.categories,
                                layout: section.layout,
                                onCategoryTap: (c) {
                                  final cid = c['id'];
                                  if (cid != null) {
                                    context.push(
                                      '/category/$cid',
                                      extra: '${c['name'] ?? section.title}',
                                    );
                                  }
                                },
                                onViewAll: () => context.go('/catalog'),
                              )
                            else
                              HomeSectionSlider(
                                title: section.title.isNotEmpty
                                    ? section.title
                                    : 'دسته‌بندی‌ها',
                                products: section.products,
                                currency: b.store.currencySymbol,
                                cardHeight: section.cardHeight,
                                onProductTap: (p) {
                                  final pid = p['id'];
                                  if (pid != null) {
                                    context.push('/product/$pid');
                                  }
                                },
                                onViewAll: () {
                                  if (section.categoryIds.length == 1) {
                                    context.push(
                                      '/category/${section.categoryIds.first}',
                                      extra: section.title,
                                    );
                                  } else {
                                    context.go('/catalog');
                                  }
                                },
                              ),
                            const SizedBox(height: 16),
                          ],
                        ],
                      ),
                    ),
                    homeBody,
                    withHomeGutter(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 16),
                          BlogSection(
                              onPostTap: (id) => context.push('/blog/$id')),
                        ],
                      ),
                    ),
                  ],
                );
              },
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

  static Map<String, dynamic> _saleProductToMap(Product p) => {
        'id': p.id,
        'name': p.name,
        'image': p.image,
        'price': p.price,
        'regular_price': p.regularPrice,
        'sale_price': p.salePrice,
        'on_sale': p.onSale,
        'rating': p.rating,
        'rating_count': p.ratingCount,
        'short_description': p.shortDescription,
        'colors': p.colors,
      };

  Widget _discountPill(String label) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.green.withValues(alpha: 0.08),
      ),
      child:
          Text(label, style: const TextStyle(color: Colors.green)),
    );
  }

  Widget _landingBody(dynamic landing, String currency) {
    final featured = landing.featured as List;
    final categories = landing.categories as List;
    final featuredMaps = featured
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final discountedOffers =
        featuredMaps.where(isDiscountedOffer).toList();
    final featuredOffers =
        discountedOffers.isNotEmpty ? discountedOffers : featuredMaps;
    // Fallback: when the landing payload carries no featured products
    // (demo seed, or no featured IDs configured in WP), load the
    // discounted products from the catalog so the rail is never empty.
    final saleAsync = landing.showFeatured && featuredOffers.isEmpty
        ? ref.watch(saleProductsProvider)
        : null;
    final offerProducts = featuredOffers.isNotEmpty
        ? featuredOffers
        : saleAsync?.maybeWhen(
                data: (items) => items.map(_saleProductToMap).toList(),
                orElse: () => const <Map<String, dynamic>>[],
              ) ??
              const <Map<String, dynamic>>[];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // App-discount banner helper
                Consumer(builder: (context, ref, _) {
                  final d = ref.watch(discountProvider(248000));
                  return d.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (v) => (v == null || v.label.isEmpty)
                        ? const SizedBox.shrink()
                        : Container(
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: Colors.green.withValues(alpha: 0.08),
                            ),
                            child: Text(v.label,
                                style: const TextStyle(color: Colors.green)),
                          ),
                  );
                }),
                if (landing.showCategories && categories.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('دسته‌بندی‌ها',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 48,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final c = categories[i] as Map;
                        return ActionChip(
                          label: Text('${c['name'] ?? ''}'),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                          onPressed: () => context.go('/catalog'),
                        );
                      },
                    ),
                  ),
                ],
              ],
              ),
            ),
          if (landing.showFeatured) ...[
            const SizedBox(height: 16),
            SpecialOffersSlider(
              products: offerProducts,
              currency: currency,
              onViewAll: () => context.push(
                '/search?on_sale=1',
                extra: 'تخفیفات ویژه',
              ),
              onProductTap: (p) {
                final pid = p['id'];
                if (pid != null) context.push('/product/$pid');
              },
            ),
          ],
          if (landing.showNewArrivals)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Text('جدیدترین‌ها (به‌زودی)',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ),
        ],
      ),
    );
  }
}
