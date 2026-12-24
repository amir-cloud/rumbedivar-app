class OnboardingSlide {
  final String image;
  final String title;
  final String content;

  const OnboardingSlide({
    this.image = '',
    this.title = '',
    this.content = '',
  });

  factory OnboardingSlide.fromJson(Map<String, dynamic> json) {
    return OnboardingSlide(
      image: (json['image'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
    );
  }

  bool get hasContent =>
      image.trim().isNotEmpty || title.trim().isNotEmpty || content.trim().isNotEmpty;
}

/// One home-slider banner: a single image plus an optional tap target.
/// The plugin stores [linkType] ('none' | 'page' | 'url'), the custom
/// [linkUrl] and the selected WordPress [pageId]; GET /landing resolves
/// the tap target into [url] (WP permalink for pages, [linkUrl] verbatim
/// for custom links — an in-app route like '/catalog' stays internal).
class HomeSlide {
  final String image;
  final String linkType;
  final String linkUrl;
  final int pageId;
  final String pageUrl;
  final String pageTitle;
  final String url;

  const HomeSlide({
    this.image = '',
    this.linkType = 'none',
    this.linkUrl = '',
    this.pageId = 0,
    this.pageUrl = '',
    this.pageTitle = '',
    this.url = '',
  });

  factory HomeSlide.fromJson(Map<String, dynamic> json) {
    return HomeSlide(
      image: (json['image'] ?? '').toString(),
      linkType: (json['link_type'] ?? json['linkType'] ?? 'none').toString(),
      linkUrl: (json['link_url'] ?? json['linkUrl'] ?? '').toString(),
      pageId: int.tryParse('${json['page_id'] ?? json['pageId'] ?? 0}') ?? 0,
      pageUrl: (json['page_url'] ?? json['pageUrl'] ?? '').toString(),
      pageTitle:
          (json['page_title'] ?? json['pageTitle'] ?? json['title'] ?? '')
              .toString(),
      url: (json['url'] ?? json['link'] ?? '').toString(),
    );
  }

  /// Resolved tap target: API-provided [url] wins, then the per-type field.
  String get target {
    if (url.trim().isNotEmpty) return url.trim();
    if (linkType == 'page') return pageUrl.trim();
    if (linkType == 'url') return linkUrl.trim();
    return '';
  }

  bool get hasImage => image.trim().isNotEmpty;
  bool get hasLink => target.isNotEmpty;
}

/// One page-builder section on Home: a titled product slider built from
/// one or more product categories. The plugin stores [title] +
/// [categoryIds] (ordered; reorderable in WP admin) and GET /landing
/// resolves [products] for enabled sections.
class HomeSection {
  final String title;
  final List<int> categoryIds;
  final List<String> categoryNames;
  final bool enabled;

  /// Card height in px, configured per section in WP (140–320, default 200).
  final int cardHeight;
  final List<Map<String, dynamic>> products;

  /// Block kind: 'slider' (default, category products), 'banner'
  /// (single advertising image, tappable) or 'categories' (avatar slider
  /// of the categories themselves; see [layout]).
  final String type;

  /// Categories-block layout: 'single' (one avatar row, scrollable) or
  /// 'multi' (two avatar rows, scrollable by column).
  final String layout;

  /// Categories-block items as resolved by the API
  /// ({id, name, slug, count, image} maps), in selected order.
  final List<Map<String, dynamic>> categories;

  /// Banner-only fields: image URL and tap target.
  /// [linkType]: 'page' (internal app page in [page]), 'url' (custom
  /// in-app link in [linkUrl]) or 'none'. [url] is the resolved target
  /// provided by the API.
  final String image;
  final String linkType;
  final String page;
  final String linkUrl;
  final String url;

  const HomeSection({
    this.title = '',
    this.categoryIds = const [],
    this.categoryNames = const [],
    this.enabled = true,
    this.cardHeight = 200,
    this.products = const [],
    this.type = 'slider',
    this.layout = 'single',
    this.categories = const [],
    this.image = '',
    this.linkType = 'none',
    this.page = '',
    this.linkUrl = '',
    this.url = '',
  });

  bool get isBanner => type == 'banner';
  bool get isCategories => type == 'categories';
  bool get isMultiRow => layout == 'multi';

  /// Resolved banner tap target (internal route or absolute URL).
  String get target {
    if (url.trim().isNotEmpty) return url.trim();
    if (linkType == 'page') return page.trim();
    if (linkType == 'url') return linkUrl.trim();
    return '';
  }

  bool get hasLink => target.isNotEmpty;
  bool get hasImage => image.trim().isNotEmpty;

  factory HomeSection.fromJson(Map<String, dynamic> json) {
    List<int> idsOf(dynamic v) {
      if (v is! List) return const [];
      return v
          .map((e) => int.tryParse('$e') ?? 0)
          .where((i) => i > 0)
          .toList();
    }

    List<String> namesOf(dynamic v) {
      if (v is! List) return const [];
      return v.map((e) => '$e').where((s) => s.isNotEmpty).toList();
    }

    List<Map<String, dynamic>> productsOf(dynamic v) {
      if (v is! List) return const [];
      return v
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    bool flag(dynamic v, bool fallback) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) return v == '1' || v.toLowerCase() == 'true';
      return fallback;
    }

    final names = namesOf(json['category_names'] ?? json['categoryNames']);
    final rawTitle = (json['title'] ?? '').toString();
    final rawHeight =
        int.tryParse('${json['card_height'] ?? json['cardHeight'] ?? ''}') ??
            0;
    return HomeSection(
      title: rawTitle.isNotEmpty ? rawTitle : (names.isNotEmpty ? names.first : ''),
      categoryIds: idsOf(json['category_ids'] ?? json['categoryIds']),
      categoryNames: names,
      enabled: flag(json['enabled'], true),
      cardHeight: rawHeight > 0 ? rawHeight.clamp(140, 320) : 200,
      products: productsOf(json['products']),
      type: const ['banner', 'categories']
              .contains('${json['type'] ?? 'slider'}')
          ? '${json['type']}'
          : 'slider',
      layout: '${json['layout'] ?? 'single'}' == 'multi' ? 'multi' : 'single',
      categories: productsOf(json['categories']),
      image: (json['image'] ?? '').toString(),
      linkType: (json['link_type'] ?? json['linkType'] ?? 'none').toString(),
      page: (json['page'] ?? '').toString(),
      linkUrl: (json['link_url'] ?? json['linkUrl'] ?? '').toString(),
      url: (json['url'] ?? json['link'] ?? '').toString(),
    );
  }

  bool get hasProducts => products.isNotEmpty;
}

/// Landing DTO per plugin GET /landing (Issue #2 Step 2).
/// All fields optional — WP drives UI with no app code change.
class LandingData {
  final String heroTitle;
  final String heroSubtitle;
  final String heroImage;
  final String ctaText;
  final String ctaUrl;
  final bool showCategories;
  final bool showFeatured;
  final bool showBestsellers;
  final bool showNewArrivals;
  final bool onboardingEnabled;
  final List<OnboardingSlide> onboardingSlides;
  final bool showSlider;
  final List<HomeSlide> sliderSlides;
  final List<HomeSection> homeSections;
  final List<Map<String, dynamic>> featured;
  final List<Map<String, dynamic>> categories;

  const LandingData({
    this.heroTitle = 'روم به دیوار',
    this.heroSubtitle = 'هرچیزی که روتون نمیشه بخرید!',
    this.heroImage = '',
    this.ctaText = 'مشاهده کاتالوگ',
    this.ctaUrl = '/catalog',
    this.showCategories = true,
    this.showFeatured = true,
    this.showBestsellers = false,
    this.showNewArrivals = false,
    this.onboardingEnabled = false,
    this.onboardingSlides = const [],
    this.showSlider = false,
    this.sliderSlides = const [],
    this.homeSections = const [],
    this.featured = const [],
    this.categories = const [],
  });

  factory LandingData.fromJson(Map<String, dynamic> json) {
    final root = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final settings = root['landing'] is Map<String, dynamic>
        ? root['landing'] as Map<String, dynamic>
        : root;

    List<Map<String, dynamic>> listOf(dynamic v) {
      if (v is List) {
        return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      return const [];
    }

    List<OnboardingSlide> slidesOf(dynamic v) {
      if (v is! List) return const [];
      return v
          .whereType<Map>()
          .map((e) => OnboardingSlide.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.hasContent)
          .toList();
    }

    List<HomeSlide> homeSlidesOf(dynamic v) {
      if (v is! List) return const [];
      return v
          .whereType<Map>()
          .map((e) => HomeSlide.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.hasImage)
          .toList();
    }

    List<HomeSection> sectionsOf(dynamic v) {
      if (v is! List) return const [];
      return v
          .whereType<Map>()
          .map((e) => HomeSection.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.isBanner
              ? s.hasImage
              : s.isCategories
                  ? s.categories.isNotEmpty
                  : (s.categoryIds.isNotEmpty || s.hasProducts))
          .toList();
    }

    bool flag(dynamic v, bool fallback) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) return v == '1' || v.toLowerCase() == 'true';
      return fallback;
    }

    return LandingData(
      heroTitle: (settings['hero_title'] ?? settings['heroTitle'] ?? 'روم به دیوار').toString(),
      heroSubtitle: (settings['hero_subtitle'] ??
              settings['heroSubtitle'] ??
              'هرچیزی که روتون نمیشه بخرید!')
          .toString(),
      heroImage: (settings['hero_image'] ?? settings['heroImage'] ?? '').toString(),
      ctaText: (settings['cta_text'] ?? settings['ctaText'] ?? 'مشاهده کاتالوگ').toString(),
      ctaUrl: (settings['cta_url'] ?? settings['ctaUrl'] ?? '/catalog').toString(),
      showCategories: flag(settings['show_categories'] ?? settings['showCategories'], true),
      showFeatured: flag(settings['show_featured'] ?? settings['showFeatured'], true),
      showBestsellers:
          flag(settings['show_bestsellers'] ?? settings['showBestsellers'], false),
      showNewArrivals:
          flag(settings['show_new_arrivals'] ?? settings['showNewArrivals'], false),
      onboardingEnabled:
          flag(settings['onboarding_enabled'] ?? settings['onboardingEnabled'], false),
      onboardingSlides: slidesOf(
          settings['onboarding_slides'] ?? settings['onboardingSlides']),
      showSlider: flag(settings['show_slider'] ?? settings['showSlider'], false),
      sliderSlides: homeSlidesOf(
          settings['slider_slides'] ?? settings['sliderSlides']),
      homeSections: sectionsOf(
          settings['home_sections'] ?? settings['homeSections']),
      featured: listOf(root['featured']),
      categories: listOf(root['categories']),
    );
  }
}

/// App-discount banner helper GET /ordering/app-discount?subtotal=
class AppDiscount {
  final String label;
  final double amount;
  const AppDiscount({this.label = '', this.amount = 0});

  factory AppDiscount.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    return AppDiscount(
      label: (data['label'] ?? data['message'] ?? '').toString(),
      amount: ((data['amount'] ?? data['discount'] ?? 0) as num?)?.toDouble() ?? 0,
    );
  }
}
