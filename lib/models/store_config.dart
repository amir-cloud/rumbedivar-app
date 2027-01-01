/// Store + Config DTOs per plugin rumbedivar/v1 GET /store, GET /config.
class StoreInfo {
  final String currencySymbol;
  final int numDecimals;
  final double minOrderAmount;
  final int maxQuantityPerItem;
  final bool orderingEnabled;

  /// Seller identity from GET /store (`store_name`/`store_url`); shown on
  /// the order invoice. Empty on older servers.
  final String name;
  final String url;

  const StoreInfo({
    this.currencySymbol = 'تومان',
    this.numDecimals = 0,
    this.minOrderAmount = 0,
    this.maxQuantityPerItem = 99,
    this.orderingEnabled = true,
    this.name = '',
    this.url = '',
  });

  factory StoreInfo.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    double numDouble(dynamic v, [double fallback = 0]) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? fallback;
      return fallback;
    }

    int numInt(dynamic v, [int fallback = 0]) {
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v) ?? fallback;
      return fallback;
    }

    bool flag(dynamic v, bool fallback) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) {
        final s = v.toLowerCase();
        if (s == '1' || s == 'true' || s == 'yes') return true;
        if (s == '0' || s == 'false' || s == 'no') return false;
      }
      return fallback;
    }

    return StoreInfo(
      name: (data['store_name'] ?? data['name'] ?? '').toString(),
      url: (data['store_url'] ?? data['url'] ?? '').toString(),
      currencySymbol:
          (data['currency_symbol'] ?? data['currencySymbol'] ?? 'تومان')
              .toString(),
      numDecimals: numInt(data['num_decimals'] ?? data['numDecimals'] ?? 0),
      minOrderAmount: numDouble(
          data['min_order_amount'] ?? data['minOrderAmount'] ?? 0),
      maxQuantityPerItem: numInt(
          data['max_quantity_per_item'] ?? data['maxQuantityPerItem'] ?? 99,
          99),
      orderingEnabled: flag(
          data['ordering_enabled'] ?? data['orderingEnabled'] ?? true, true),
    );
  }
}

/// Server-driven app style variants (GET /config → config.appearance).
/// Raw enum names; widgets map them via each style's `fromName` with
/// fallback to the current/ecommerce defaults.
///
/// `selectors` toggles whether each demo style switcher is shown:
/// `"appearance": { "selectors": { "home_style": false, ... } }`
/// (top-level `"selectors"` is also accepted). Missing keys default true.
class AppearanceConfig {
  final String homeStyle;
  final String productCardStyle;
  final String inputStyle;
  final String buttonStyle;
  final String? homeBackgroundColor;
  final String? pageBackgroundColor;
  final bool homeSelectorEnabled;
  final bool productCardSelectorEnabled;
  final bool inputSelectorEnabled;
  final bool buttonSelectorEnabled;

  const AppearanceConfig({
    this.homeStyle = 'current',
    this.productCardStyle = 'ecommerce',
    this.inputStyle = 'current',
    this.buttonStyle = 'current',
    this.homeBackgroundColor,
    this.pageBackgroundColor,
    this.homeSelectorEnabled = true,
    this.productCardSelectorEnabled = true,
    this.inputSelectorEnabled = true,
    this.buttonSelectorEnabled = true,
  });

  /// True if at least one demo style selector is enabled.
  bool get anySelectorEnabled =>
      homeSelectorEnabled ||
      productCardSelectorEnabled ||
      inputSelectorEnabled ||
      buttonSelectorEnabled;

  factory AppearanceConfig.fromJson(Map<String, dynamic> json) {
    final root = json['config'] is Map
        ? Map<String, dynamic>.from(json['config'] as Map)
        : json;
    final data = root['data'] is Map<String, dynamic>
        ? root['data'] as Map<String, dynamic>
        : root;
    final appearance =
        data['appearance'] is Map ? data['appearance'] as Map : const {};
    String pick(String snake, String camel, String fallback) {
      final v = appearance[snake] ?? appearance[camel] ?? data[snake] ?? data[camel];
      return v is String && v.isNotEmpty ? v : fallback;
    }

    String? pickColor(String snake, String camel) {
      final value = appearance[snake] ?? appearance[camel];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    final selectors = appearance['selectors'] is Map
        ? appearance['selectors'] as Map
        : (data['selectors'] is Map ? data['selectors'] as Map : const {});
    bool pickFlag(String snake, String camel) {
      final v = selectors[snake] ?? selectors[camel];
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) {
        final s = v.toLowerCase();
        if (s == '0' || s == 'false' || s == 'no') return false;
        if (s == '1' || s == 'true' || s == 'yes') return true;
      }
      return true;
    }

    return AppearanceConfig(
      homeStyle: pick('home_style', 'homeStyle', 'current'),
      productCardStyle:
          pick('product_card_style', 'productCardStyle', 'ecommerce'),
      inputStyle: pick('input_style', 'inputStyle', 'current'),
      buttonStyle: pick('button_style', 'buttonStyle', 'current'),
      homeBackgroundColor:
          pickColor('home_background_color', 'homeBackgroundColor'),
      pageBackgroundColor:
          pickColor('page_background_color', 'pageBackgroundColor'),
      homeSelectorEnabled: pickFlag('home_style', 'homeStyle'),
      productCardSelectorEnabled:
          pickFlag('product_card_style', 'productCardStyle'),
      inputSelectorEnabled: pickFlag('input_style', 'inputStyle'),
      buttonSelectorEnabled: pickFlag('button_style', 'buttonStyle'),
    );
  }
}

/// Favorites switches (GET /config → favorites). Favorites themselves
/// are stored on the device; the server only gates the feature/title.
class FavoritesConfig {
  final bool enabled;
  final String title;

  static const String defaultTitle = 'محصولات مورد علاقه';

  const FavoritesConfig({this.enabled = true, this.title = defaultTitle});

  String get displayTitle => title.trim().isNotEmpty ? title : defaultTitle;

  factory FavoritesConfig.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final f = data['favorites'] is Map
        ? data['favorites'] as Map
        : const <String, dynamic>{};
    final v = f['enabled'];
    final enabled = v is bool
        ? v
        : v is num
            ? v != 0
            : v is String
                ? (v == '1' || v.toLowerCase() == 'true')
                : true;
    final rawTitle = (f['title'] ?? '').toString().trim();
    return FavoritesConfig(
      enabled: enabled,
      title: rawTitle.isNotEmpty ? rawTitle : defaultTitle,
    );
  }
}

/// Terms & conditions shown on the product page (GET /config → terms).
/// Admin-editable in WP (Rumbedivar → Terms); missing block = defaults.
class TermsConfig {
  final bool enabled;
  final String title;
  final List<String> items;

  static const String defaultTitle = 'شرایط و قوانین';
  static const List<String> defaultItems = [
    'امکان بازگشت کالا تا ۷ روز پس از تحویل در صورت انطباق نداشتن با سفارش',
    'ارسال سفارش‌ها بین ۲۴ تا ۴۸ ساعت کاری انجام می‌شود',
    'پرداخت امن و امکان پرداخت در محل برای سفارش‌های واجد شرایط',
    'در صورت بروز مشکل در سفارش، پشتیبانی پاسخ‌گو است',
  ];

  const TermsConfig(
      {this.enabled = true,
      this.title = defaultTitle,
      this.items = defaultItems});

  /// Title to actually display (falls back when admin cleared it).
  String get displayTitle => title.trim().isNotEmpty ? title : defaultTitle;

  factory TermsConfig.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final t =
        data['terms'] is Map ? data['terms'] as Map : const <String, dynamic>{};
    bool flag(dynamic v, bool fallback) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) {
        final s = v.toLowerCase();
        if (s == '1' || s == 'true' || s == 'yes') return true;
        if (s == '0' || s == 'false' || s == 'no') return false;
      }
      return fallback;
    }

    final rawTitle = (t['title'] ?? '').toString().trim();
    List<String> items = defaultItems;
    final rawItems = t['items'];
    if (rawItems is List) {
      items = rawItems
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return TermsConfig(
      enabled: flag(t['enabled'], true),
      title: rawTitle.isNotEmpty ? rawTitle : defaultTitle,
      items: items,
    );
  }
}

/// Customer-club switches (GET /config → loyalty). Points, missions,
/// rewards and discount codes themselves come from GET /loyalty;
/// the server only gates the feature and the Home icon here.
class LoyaltyConfig {
  final bool enabled;
  final bool showHomeIcon;
  final String title;

  static const String defaultTitle = 'باشگاه مشتریان';

  const LoyaltyConfig({
    this.enabled = true,
    this.showHomeIcon = true,
    this.title = defaultTitle,
  });

  String get displayTitle => title.trim().isNotEmpty ? title : defaultTitle;

  factory LoyaltyConfig.fromJson(Map<String, dynamic> json) {
    // Accept the real GET /config wire shape ({success, config:{...}}),
    // the {data:{...}} envelope, and the bare config object the other
    // sections expect.
    final Map<String, dynamic> data = json['config'] is Map
        ? Map<String, dynamic>.from(json['config'] as Map)
        : (json['data'] is Map
            ? Map<String, dynamic>.from(json['data'] as Map)
            : json);
    final l =
        data['loyalty'] is Map ? data['loyalty'] as Map : const <String, dynamic>{};
    bool flag(dynamic v, bool fallback) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) {
        final s = v.toLowerCase();
        if (s == '1' || s == 'true' || s == 'yes') return true;
        if (s == '0' || s == 'false' || s == 'no') return false;
      }
      return fallback;
    }

    final rawTitle = (l['title'] ?? '').toString().trim();
    return LoyaltyConfig(
      enabled: flag(l['enabled'], true),
      showHomeIcon: flag(l['show_home_icon'] ?? l['showHomeIcon'], true),
      title: rawTitle.isNotEmpty ? rawTitle : defaultTitle,
    );
  }
}

/// Map/geocoding service keys (GET /config → maps).
/// Empty key = the app falls back to the keyless Nominatim geocoder.
class MapsConfig {
  final String neshanApiKey;

  const MapsConfig({this.neshanApiKey = ''});

  factory MapsConfig.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final maps = data['maps'] is Map ? data['maps'] as Map : const {};
    String pick(String a, String b) =>
        (maps[a] ?? data[b] ?? '').toString().trim();
    return MapsConfig(
      neshanApiKey: pick('neshan_api_key', 'neshan_api_key'),
    );
  }
}

class SupportConfig {
  final bool faqEnabled;
  final bool whatsappEnabled;
  final String whatsappNumber;
  final bool chatEnabled;
  final String chatTitle;
  final String chatUrl;

  const SupportConfig({
    this.faqEnabled = true,
    this.whatsappEnabled = false,
    this.whatsappNumber = '',
    this.chatEnabled = false,
    this.chatTitle = 'چت آنلاین',
    this.chatUrl = '',
  });

  factory SupportConfig.fromJson(Map<String, dynamic> json) {
    final root = json['config'] is Map
        ? Map<String, dynamic>.from(json['config'] as Map)
        : json;
    final data = root['data'] is Map ? root['data'] as Map : root;
    final support = data['support'] is Map ? data['support'] as Map : const {};

    bool flag(dynamic value, bool fallback) {
      if (value is bool) return value;
      if (value is num) return value != 0;
      if (value is String) {
        final normalized = value.toLowerCase();
        if (normalized == '1' || normalized == 'true' || normalized == 'yes') {
          return true;
        }
        if (normalized == '0' || normalized == 'false' || normalized == 'no') {
          return false;
        }
      }
      return fallback;
    }

    final rawTitle = (support['chat_title'] ?? '').toString().trim();
    return SupportConfig(
      faqEnabled: flag(support['faq_enabled'], true),
      whatsappEnabled: flag(support['whatsapp_enabled'], false),
      whatsappNumber: (support['whatsapp_number'] ?? '').toString().trim(),
      chatEnabled: flag(support['chat_enabled'], false),
      chatTitle: rawTitle.isEmpty ? 'چت آنلاین' : rawTitle,
      chatUrl: (support['chat_url'] ?? '').toString().trim(),
    );
  }
}

class AppConfig {
  final bool enableRegistration;
  final bool orderNotesEnabled;
  final AppearanceConfig appearance;
  final TermsConfig terms;
  final FavoritesConfig favorites;
  final LoyaltyConfig loyalty;
  final MapsConfig maps;
  final SupportConfig support;
  final Map<String, bool> apiToggles;
  final Map<String, bool> filterFlags;

  const AppConfig({
    this.enableRegistration = true,
    this.orderNotesEnabled = true,
    this.appearance = const AppearanceConfig(),
    this.terms = const TermsConfig(),
    this.favorites = const FavoritesConfig(),
    this.loyalty = const LoyaltyConfig(),
    this.maps = const MapsConfig(),
    this.support = const SupportConfig(),
    this.apiToggles = const {},
    this.filterFlags = const {},
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    final root = json['config'] is Map
        ? Map<String, dynamic>.from(json['config'] as Map)
        : json;
    final data = root['data'] is Map<String, dynamic>
        ? root['data'] as Map<String, dynamic>
        : root;
    bool flag(dynamic v, bool fallback) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) {
        final s = v.toLowerCase();
        if (s == '1' || s == 'true' || s == 'yes') return true;
        if (s == '0' || s == 'false' || s == 'no') return false;
      }
      return fallback;
    }

    final toggles = <String, bool>{};
    final rawApi = data['api'];
    if (rawApi is Map<String, dynamic>) {
      rawApi.forEach((k, v) {
        if (v is bool) {
          toggles[k] = v;
        } else if (v is num) {
          toggles[k] = v != 0;
        } else if (v is String) {
          toggles[k] = v == '1' || v.toLowerCase() == 'true';
        } else if (v is Map && v['enabled'] is bool) {
          toggles[k] = v['enabled'] as bool;
        }
      });
    }
    // woocommerce.filter_* flags drive catalog chips (Step 3).
    final filters = <String, bool>{};
    void absorb(Map? m, [String prefix = '']) {
      m?.forEach((k, v) {
        final key = '$prefix$k'.toString();
        if (v is bool) {
          filters[key] = v;
        } else if (v is num) {
          filters[key] = v != 0;
        } else if (v is Map) {
          absorb(v, '$key.');
        }
      });
    }

    absorb(data['woocommerce'] as Map?);
    absorb(data['filters'] as Map?);
    data.forEach((k, v) {
      if (k.toString().startsWith('filter_') && (v is bool || v is num)) {
        filters[k.toString()] = v is bool ? v : (v as num) != 0;
      }
    });
    // Plugin nests ordering flags; app reads them top-level.
    final ordering =
        data['ordering'] is Map ? data['ordering'] as Map : null;
    return AppConfig(
      enableRegistration: flag(
          data['enable_registration'] ?? data['enableRegistration'] ?? true,
          true),
      orderNotesEnabled: flag(
          data['order_notes_enabled'] ??
              data['orderNotesEnabled'] ??
              ordering?['order_notes_enabled'] ??
              true,
          true),
      appearance: AppearanceConfig.fromJson(data),
      terms: TermsConfig.fromJson(data),
      favorites: FavoritesConfig.fromJson(data),
      loyalty: LoyaltyConfig.fromJson(data),
      maps: MapsConfig.fromJson(data),
      support: SupportConfig.fromJson(data),
      apiToggles: toggles,
      filterFlags: filters,
    );
  }

  bool isDisabled(String key) => apiToggles[key] == false;

  /// Chip visible unless server explicitly disables filter_*.
  bool filterOn(String name, {bool fallback = true}) {
    for (final e in filterFlags.entries) {
      final k = e.key.toLowerCase();
      if (k == 'filter_$name' ||
          k.endsWith('.$name') ||
          k.endsWith('_$name') ||
          k == name) {
        return e.value;
      }
    }
    return fallback;
  }
}
