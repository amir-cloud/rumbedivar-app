import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../core/app_error.dart';
import '../data/iran_regions.dart';
import '../models/customer.dart';
import '../providers/app_providers.dart';
import '../services/geocoding_service.dart';
import '../theme/negarshop_theme.dart';
import '../widgets/button_styles/styled_button.dart';

/// The single postal address form, backed by controllers.
/// محله/پلاک/واحد are stored in WooCommerce address_2 (segment-joined,
/// so they round-trip through the generic billing/shipping maps).
class _AddressForm {
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final phone = TextEditingController();
  final state = TextEditingController();
  final city = TextEditingController();
  final neighborhood = TextEditingController();
  final address = TextEditingController();
  final plate = TextEditingController();
  final unit = TextEditingController();
  final postcode = TextEditingController();

  List<TextEditingController> get _all => [
        firstName,
        lastName,
        phone,
        state,
        city,
        neighborhood,
        address,
        plate,
        unit,
        postcode,
      ];

  void fill(Map<String, dynamic> m) {
    firstName.text = '${m['first_name'] ?? ''}';
    lastName.text = '${m['last_name'] ?? ''}';
    phone.text = '${m['phone'] ?? ''}';
    state.text = '${m['state'] ?? ''}';
    city.text = '${m['city'] ?? ''}';
    address.text = '${m['address_1'] ?? m['address'] ?? ''}';
    final addr2 = '${m['address_2'] ?? ''}';
    final match = RegExp(r'پلاک\s*(\S+).*واحد\s*(\S+)').firstMatch(addr2);
    if (match != null) {
      plate.text = match.group(1) ?? '';
      unit.text = match.group(2) ?? '';
    } else {
      final plateOnly = RegExp(r'پلاک\s*(\S+)').firstMatch(addr2);
      if (plateOnly != null) plate.text = plateOnly.group(1) ?? '';
      final unitOnly = RegExp(r'واحد\s*(\S+)').firstMatch(addr2);
      if (unitOnly != null) unit.text = unitOnly.group(1) ?? '';
    }
    // Neighborhood: explicit key, else the non-پلاک/واحد segment of address_2.
    final hood = '${m['neighborhood'] ?? ''}'.trim();
    neighborhood.text = hood.isNotEmpty
        ? hood
        : addr2
            .split('،')
            .map((e) => e.trim())
            .where((e) =>
                e.isNotEmpty &&
                !e.startsWith('پلاک') &&
                !e.startsWith('واحد'))
            .join('، ');
    postcode.text = '${m['postcode'] ?? ''}';
  }

  Map<String, dynamic> toMap() {
    final plateText = plate.text.trim();
    final unitText = unit.text.trim();
    final hoodText = neighborhood.text.trim();
    final addr2 = [
      if (hoodText.isNotEmpty) hoodText,
      if (plateText.isNotEmpty) 'پلاک $plateText',
      if (unitText.isNotEmpty) 'واحد $unitText',
    ].join('، ');
    return {
      'first_name': firstName.text.trim(),
      'last_name': lastName.text.trim(),
      'phone': phone.text.trim(),
      'state': state.text.trim(),
      'city': city.text.trim(),
      if (hoodText.isNotEmpty) 'neighborhood': hoodText,
      'address_1': address.text.trim(),
      'address_2': addr2,
      'postcode': postcode.text.trim(),
    };
  }

  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
  }
}

/// Billing + shipping addresses (Customer billing/shipping maps).
/// With no saved address, shows an empty state whose «+ افزودن آدرس»
/// button opens a sheet with a map and manual/location registration.
class AddressesPage extends ConsumerStatefulWidget {
  const AddressesPage({super.key});

  @override
  ConsumerState<AddressesPage> createState() => _AddressesPageState();
}

class _AddressesPageState extends ConsumerState<AddressesPage> {
  final _formKey = GlobalKey<FormState>();
  final _form = _AddressForm();
  bool _init = false;
  bool _saving = false;
  bool _showForms = false;
  String? _msg;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  static bool _mapHasValues(Map<String, dynamic> m) =>
      m.values.any((v) => '${v ?? ''}'.trim().isNotEmpty);

  void _fill(Customer c) {
    if (_init) return;
    _init = true;
    _form.fill(_mapHasValues(c.shipping) ? c.shipping : c.billing);
    if (_mapHasValues(c.billing) || _mapHasValues(c.shipping)) {
      _showForms = true;
    }
  }

  void _openAddSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => _AddAddressSheet(
        onManual: () {
          Navigator.of(sheetCtx).pop();
          setState(() => _showForms = true);
        },
        onLocation: (display, addr) {
          Navigator.of(sheetCtx).pop();
          setState(() {
            _showForms = true;
            if (display.isNotEmpty) _form.address.text = display;
            final a = addr ?? const <String, dynamic>{};
            _form.city.text =
                '${a['city'] ?? a['town'] ?? a['village'] ?? ''}';
            _form.state.text = '${a['state'] ?? ''}';
            _form.neighborhood.text = '${a['neighborhood'] ?? ''}';
            _form.postcode.text = '${a['postcode'] ?? ''}';
          });
        },
      ),
    );
  }

  Future<void> _save(Customer c) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _msg = null;
    });
    try {
      final updated = await ref.read(customerServiceProvider).updateCustomer(
            Customer(
              id: c.id,
              username: c.username,
              email: c.email,
              firstName: c.firstName,
              lastName: c.lastName,
              phone: c.phone,
              nationalCode: c.nationalCode,
              birthDate: c.birthDate,
              billing: _form.toMap(),
              shipping: _form.toMap(),
            ),
          );
      ref.invalidate(customerProvider);
      ref.invalidate(meProvider);
      if (!mounted) return;
      setState(
          () => _msg = updated != null ? 'ذخیره شد' : 'پاسخی از سرور نیامد');
    } on AppError catch (e) {
      if (!mounted) return;
      setState(() => _msg = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _msg = 'خطا در ذخیره');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Required-field label: name plus a red asterisk.
  Widget _requiredLabel(String label) => Text.rich(
        TextSpan(
          children: [
            TextSpan(text: label),
            const TextSpan(
              text: ' *',
              style:
                  TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );

  InputDecoration _dropdownDecoration() => InputDecoration(
        border:
            OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  Widget _provinceField(_AddressForm form) {
    final provinces = kIranProvinces;
    final current = form.state.text.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _requiredLabel('استان'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: provinces.contains(current) ? current : null,
            hint: const Text('-'),
            decoration: _dropdownDecoration(),
        items: provinces
            .map((p) => DropdownMenuItem(value: p, child: Text(p)))
            .toList(),
        validator: (v) => (v == null || v.isEmpty) ? 'الزامی' : null,
        onChanged: (v) => setState(() {
          form.state.text = v ?? '';
          form.city.text = '';
        }),
          ),
        ],
      ),
    );
  }

  Widget _cityField(_AddressForm form) {
    final province = form.state.text.trim();
    final cities = citiesOfProvince(province);
    final current = form.city.text.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _requiredLabel('شهر'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: cities.contains(current) ? current : null,
            decoration: _dropdownDecoration(),
        hint:
            province.isEmpty ? const Text('ابتدا استان را انتخاب کنید') : null,
        items: cities
            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
            .toList(),
        validator: (v) => (v == null || v.isEmpty) ? 'الزامی' : null,
        onChanged: (v) => setState(() => form.city.text = v ?? ''),
          ),
        ],
      ),
    );
  }

  Widget _section(_AddressForm form) {
    Widget field(TextEditingController c, String label,
        {TextInputType? keyboard,
        int maxLines = 1,
        bool required = true,
        String? hint}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            required ? _requiredLabel(label) : Text(label),
            const SizedBox(height: 6),
            TextFormField(
              controller: c,
              keyboardType: keyboard,
              maxLines: maxLines,
              validator: required
                  ? (v) => (v ?? '').trim().isEmpty ? 'الزامی' : null
                  : null,
              decoration: InputDecoration(
                hintText: hint,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      );
    }

    Widget pair(Widget a, Widget b) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ],
        );

    // Two fields per row; the street address stays full-width alone.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pair(
          field(form.firstName, 'نام'),
          field(form.lastName, 'نام خانوادگی'),
        ),
        pair(
          field(form.phone, 'موبایل', keyboard: TextInputType.phone),
          _provinceField(form),
        ),
        pair(
          _cityField(form),
          field(form.postcode, 'کد پستی', keyboard: TextInputType.number),
        ),
        field(form.neighborhood, 'محله',
            required: false, hint: 'مثال: فاطمی'),
        field(form.address, 'آدرس',
            maxLines: 2, hint: 'مثال: خیابان ،کوچه و جزئیات آدرس'),
        pair(
          field(form.plate, 'پلاک', keyboard: TextInputType.number),
          field(form.unit, 'واحد',
              keyboard: TextInputType.number, required: false),
        ),
      ],
    );
  }

  Widget _emptyState(BuildContext context) {
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.22),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Icon(Icons.location_off_outlined,
                  size: 64, color: NegarColors.muted),
              const SizedBox(height: 12),
              const Text('هنوز آدرسی ثبت نشده است',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _openAddSheet,
                child: const Text('+ افزودن آدرس'),
              ),
              const SizedBox(height: 8),
              const Text(
                'برای ارسال سفارش باید موقعیت مکانی را دقیق ثبت کنید.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12, color: NegarColors.muted, height: 1.6),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final customer = ref.watch(customerProvider);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: customer.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('خطا در بارگذاری پروفایل'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(customerProvider),
                child: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
        data: (c) {
          if (c == null) return const Center(child: Text('پروفایل یافت نشد'));
          _fill(c);
          if (!_showForms) return _emptyState(context);
          final scheme = Theme.of(context).colorScheme;
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _section(_form),
              if (_msg != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _msg!,
                    style: TextStyle(
                      color:
                          _msg == 'ذخیره شد' ? Colors.green.shade700 : scheme.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              SizedBox(
                height: 48,
                child: StyledButton(
                  label:
                      _saving ? 'در حال افزودن...' : 'افزودن آدرس جدید',
                  fontSize: 14,
                  loading: _saving,
                  onPressed: _saving ? null : () => _save(c),
                ),
              ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Bottom sheet for adding an address: an OpenStreetMap picker on top,
/// and manual-entry / use-this-location actions below it. Picking a
/// point (tap, search result, or «موقعیت من») reverse-geocodes it via
/// [GeocodingService] (Neshan when a key is configured, else Nominatim)
/// and previews استان/شهر/محله before the user confirms.
class _AddAddressSheet extends ConsumerStatefulWidget {
  const _AddAddressSheet(
      {required this.onManual, required this.onLocation});

  final VoidCallback onManual;
  final void Function(String display, Map<String, dynamic>? address)
      onLocation;

  @override
  ConsumerState<_AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends ConsumerState<_AddAddressSheet> {
  static const LatLng _tehran = LatLng(35.6892, 51.3890);
  final _mapCtrl = MapController();
  final _searchCtrl = TextEditingController();
  LatLng? _picked;
  bool _locating = false;
  bool _locatingMe = false;
  bool _resolvingPlace = false;
  int _reverseSeq = 0;
  String? _locError;
  bool _searching = false;
  String? _searchError;
  List<GeocodedPlace> _results = const [];
  String? _selectedDisplay;
  GeocodedPlace? _pickedPlace;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _mapCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchPlace() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _searching = true;
      _searchError = null;
      _results = const [];
    });
    try {
      final items = await ref.read(geocodingServiceProvider).search(q);
      if (!mounted) return;
      setState(() {
        _searching = false;
        _results = items;
        if (items.isEmpty) _searchError = 'موردی پیدا نشد';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _searchError = 'جستجو ناموفق بود';
      });
    }
  }

  void _selectResult(GeocodedPlace place) {
    if (place.lat == null || place.lng == null) return;
    final point = LatLng(place.lat!, place.lng!);
    setState(() {
      _picked = point;
      _selectedDisplay = place.displayName;
      _pickedPlace = place;
      _results = const [];
      _searchError = null;
    });
    _mapCtrl.move(point, 15);
  }

  /// Reverse-geocodes [point]; stale results (a newer pick happened
  /// meanwhile) are dropped via [_reverseSeq].
  Future<void> _reverseAt(LatLng point) async {
    final seq = ++_reverseSeq;
    setState(() {
      _resolvingPlace = true;
      _pickedPlace = null;
    });
    GeocodedPlace? place;
    try {
      place = await ref
          .read(geocodingServiceProvider)
          .reverse(point.latitude, point.longitude);
    } catch (_) {
      place = null;
    }
    if (!mounted || seq != _reverseSeq) return;
    if (place != null && place.lat == null) {
      place = place.copyWith(lat: point.latitude, lng: point.longitude);
    }
    setState(() {
      _resolvingPlace = false;
      _pickedPlace = place;
      if (place != null && place.displayName.isNotEmpty) {
        _selectedDisplay = place.displayName;
      }
    });
  }

  Future<void> _locateMe() async {
    setState(() {
      _locatingMe = true;
      _locError = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (!mounted) return;
        setState(() {
          _locatingMe = false;
          _locError = 'سرویس مکان‌یابی در دستگاه خاموش است';
        });
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _locatingMe = false;
          _locError = 'دسترسی به موقعیت داده نشد';
        });
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      final point = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _picked = point;
        _locatingMe = false;
        _selectedDisplay = null;
      });
      _mapCtrl.move(point, 15);
      unawaited(_reverseAt(point));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locatingMe = false;
        _locError = 'یافتن موقعیت ناموفق بود';
      });
    }
  }

  Future<void> _confirmLocation() async {
    final point = _picked ?? _tehran;
    setState(() => _locating = true);
    // Reuse the preview reverse result when the point hasn't moved;
    // otherwise resolve once more before confirming.
    GeocodedPlace? place = _pickedPlace;
    if (place == null ||
        place.lat != point.latitude ||
        place.lng != point.longitude) {
      try {
        place = await ref
            .read(geocodingServiceProvider)
            .reverse(point.latitude, point.longitude);
      } catch (_) {
        place = null;
      }
    }
    if (!mounted) return;
    final display = (place != null && place.displayName.isNotEmpty)
        ? place.displayName
        : (_selectedDisplay ??
            'موقعیت انتخاب‌شده: ${point.latitude.toStringAsFixed(4)}، ${point.longitude.toStringAsFixed(4)}');
    widget.onLocation(display, place?.toAddressMap());
  }

  @override
  Widget build(BuildContext context) {
    final point = _picked ?? _tehran;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Text('افزودن آدرس',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(
                    tooltip: 'بستن',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'برای ارسال سفارش باید موقعیت مکانی را دقیق ثبت کنید.',
                style: TextStyle(
                    fontSize: 12, color: NegarColors.muted, height: 1.6),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _searchPlace(),
                decoration: InputDecoration(
                  hintText: 'جستجوی استان، شهر و محله ...',
                  suffixIcon: IconButton(
                    tooltip: 'جستجو',
                    icon: _searching
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.search),
                    onPressed: _searching ? null : _searchPlace,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: NegarColors.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: NegarColors.cardBorder),
                  ),
                ),
              ),
            ),
            if (_searchError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(_searchError!,
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.error)),
              ),
            if (_results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 180),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _results.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final item = _results[i];
                      return InkWell(
                        onTap: () => _selectResult(item),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on_outlined,
                                  size: 16, color: NegarColors.sale),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.displayName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            if (_selectedDisplay != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline,
                        size: 16, color: NegarColors.inStock),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(_selectedDisplay!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: NegarColors.muted)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 340,
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapCtrl,
                        options: MapOptions(
                          initialCenter: _tehran,
                          initialZoom: 13,
                          onTap: (tapPos, latlng) {
                            setState(() {
                              _picked = latlng;
                              _selectedDisplay = null;
                              _pickedPlace = null;
                            });
                            // Debounce: reverse-geocode shortly after the
                            // tap settles (also rate-limits the geocoder).
                            final seq = ++_reverseSeq;
                            Future.delayed(const Duration(milliseconds: 350),
                                () {
                              if (mounted && seq == _reverseSeq) {
                                unawaited(_reverseAt(latlng));
                              }
                            });
                          },
                        ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.rumbedivar.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point,
                            width: 44,
                            height: 44,
                            child: const Icon(Icons.location_on,
                                size: 40, color: NegarColors.sale),
                          ),
                        ],
                      ),
                        ],
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: ElevatedButton.icon(
                          onPressed: _locatingMe ? null : _locateMe,
                          icon: const Icon(Icons.my_location, size: 18),
                          label: const Text('موقعیت من'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_resolvingPlace)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text('در حال یافتن استان، شهر و محله…',
                        style: TextStyle(fontSize: 12)),
                  ],
                ),
              )
            else if (_pickedPlace != null && !_pickedPlace!.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (_pickedPlace!.state.isNotEmpty)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text('استان: ${_pickedPlace!.state}',
                            style: const TextStyle(fontSize: 12)),
                      ),
                    if (_pickedPlace!.city.isNotEmpty)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text('شهر: ${_pickedPlace!.city}',
                            style: const TextStyle(fontSize: 12)),
                      ),
                    if (_pickedPlace!.neighborhood.isNotEmpty)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text('محله: ${_pickedPlace!.neighborhood}',
                            style: const TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
              ),
            if (_locError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(_locError!,
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.error)),
              ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: widget.onManual,
                      child: const Text('ثبت دستی آدرس'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _locating ? null : _confirmLocation,
                      child: Text(
                          _locating ? 'در حال یافتن آدرس...' : 'ثبت موقعیت مکانی'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
