/// Store + Config DTOs per plugin rumbedivar/v1 GET /store, GET /config.
class StoreInfo {
  final String currencySymbol;
  final int numDecimals;
  final double minOrderAmount;
  final int maxQuantityPerItem;
  final bool orderingEnabled;

  const StoreInfo({
    this.currencySymbol = 'تومان',
    this.numDecimals = 0,
    this.minOrderAmount = 0,
    this.maxQuantityPerItem = 99,
    this.orderingEnabled = true,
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
  final bool homeSelectorEnabled;
  final bool productCardSelectorEnabled;
  final bool inputSelectorEnabled;
  final bool buttonSelectorEnabled;

  const AppearanceConfig({
    this.homeStyle = 'current',
    this.productCardStyle = 'ecommerce',
    this.inputStyle = 'current',
    this.buttonStyle = 'current',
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
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final appearance =
        data['appearance'] is Map ? data['appearance'] as Map : const {};
    String pick(String snake, String camel, String fallback) {
      final v = appearance[snake] ?? appearance[camel] ?? data[snake] ?? data[camel];
      return v is String && v.isNotEmpty ? v : fallback;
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
      homeSelectorEnabled: pickFlag('home_style', 'homeStyle'),
      productCardSelectorEnabled:
          pickFlag('product_card_style', 'productCardStyle'),
      inputSelectorEnabled: pickFlag('input_style', 'inputStyle'),
      buttonSelectorEnabled: pickFlag('button_style', 'buttonStyle'),
    );
  }
}

class AppConfig {
  final bool enableRegistration;
  final bool orderNotesEnabled;
  final AppearanceConfig appearance;
  final Map<String, bool> apiToggles;
  final Map<String, bool> filterFlags;

  const AppConfig({
    this.enableRegistration = true,
    this.orderNotesEnabled = true,
    this.appearance = const AppearanceConfig(),
    this.apiToggles = const {},
    this.filterFlags = const {},
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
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
