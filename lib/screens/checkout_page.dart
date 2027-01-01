import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/demo_config.dart';
import '../core/app_error.dart';
import '../models/order.dart';
import '../providers/app_providers.dart';
import '../providers/cart_provider.dart';
import '../widgets/button_styles/styled_button.dart';
import '../widgets/input_styles/input_style.dart';
import '../widgets/input_styles/styled_field.dart';
import '../widgets/order_success_sheet.dart';
import '../widgets/price.dart';

/// Real COD-only checkout (Issue #2 Step 5).
class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _addr = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _country = TextEditingController(text: 'IR');
  final _post = TextEditingController();
  final _shipAddr = TextEditingController();
  final _shipCity = TextEditingController();
  final _shipPost = TextEditingController();
  final _note = TextEditingController();
  final _coupon = TextEditingController();

  bool _copyShipping = true;
  DiscreetDelivery _delivery = DiscreetDelivery.locker;
  String? _gateway;
  String? _shipMethod;
  List<ShippingRate> _rates = const [];
  CouponInfo? _couponInfo;
  String? _ratesError;
  String? _couponError;
  bool _loadingRates = false;
  bool _submitting = false;
  String? _submitError;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _phone.dispose();
    _email.dispose();
    _addr.dispose();
    _city.dispose();
    _state.dispose();
    _country.dispose();
    _post.dispose();
    _shipAddr.dispose();
    _shipCity.dispose();
    _shipPost.dispose();
    _note.dispose();
    _coupon.dispose();
    super.dispose();
  }

  Address get _billing => Address(
        firstName: _first.text.trim(),
        lastName: _last.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        address: _addr.text.trim(),
        city: _city.text.trim(),
        state: _state.text.trim(),
        country: _country.text.trim(),
        postcode: _post.text.trim(),
      );

  Address get _shipping => _copyShipping
      ? _billing
      : Address(
          firstName: _first.text.trim(),
          lastName: _last.text.trim(),
          phone: _phone.text.trim(),
          email: _email.text.trim(),
          address: _shipAddr.text.trim(),
          city: _shipCity.text.trim(),
          state: _state.text.trim(),
          country: _country.text.trim(),
          postcode: _shipPost.text.trim(),
        );

  Future<void> _previewRates() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loadingRates = true;
      _ratesError = null;
    });
    try {
      final items = ref.read(cartProvider).items;
      final rates = await ref.read(checkoutServiceProvider).calculateShipping(_shipping, items);
      if (!mounted) return;
      setState(() {
        _rates = rates;
        if (rates.isNotEmpty && _shipMethod == null) {
          _shipMethod = rates.first.id;
        }
      });
    } on AppError catch (e) {
      if (!mounted) return;
      setState(() => _ratesError = e.code == 'endpoint_disabled' ? 'محاسبه ارسال فعلاً غیرفعال است' : e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _ratesError = 'خطا در محاسبه ارسال');
    } finally {
      if (mounted) setState(() => _loadingRates = false);
    }
  }

  Future<void> _validateCoupon() async {
    setState(() => _couponError = null);
    try {
      final info = await ref.read(checkoutServiceProvider).validateCoupon(_coupon.text);
      if (!mounted) return;
      setState(() => _couponInfo = info);
    } on AppError catch (e) {
      if (!mounted) return;
      setState(() => _couponError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _couponError = 'کد تخفیف معتبر نیست');
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_gateway == null) {
      setState(() => _submitError = 'روش پرداخت را انتخاب کنید');
      return;
    }
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final cart = ref.read(cartProvider);
      final order = await ref.read(checkoutServiceProvider).submit(
            billing: _billing,
            shipping: _shipping,
            paymentMethod: _gateway!,
            items: cart.items,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
            coupon: _coupon.text.trim().isEmpty ? null : _coupon.text.trim(),
            delivery: _delivery,
            shippingMethod: _shipMethod,
            useWooCommerceCart: ref.read(cartServiceProvider).isRemote,
          );
      await ref.read(cartProvider.notifier).clear(syncRemote: false);
      if (!mounted) return;
      await showOrderSuccessSheet(
        context,
        order,
        onViewOrders: () => context.go('/orders'),
        onContinue: () => context.go('/catalog'),
      );
    } on AppError catch (e) {
      if (!mounted) return;
      setState(() => _submitError = e.code == 'endpoint_disabled' ? 'ثبت سفارش فعلاً غیرفعال است' : e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'ثبت سفارش ناموفق بود');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _goBack() {
    final route = ModalRoute.of(context);
    if (route != null && !route.isFirst) {
      context.pop();
    } else {
      context.go('/cart');
    }
  }

  Widget _backButton() => IconButton(
        tooltip: 'بازگشت',
        icon: const Icon(Icons.arrow_back),
        onPressed: _goBack,
      );

  /// Safety net for direct-go/deep-link entry (empty back stack): system
  /// back lands on the cart instead of exiting the app. `canPop: false`
  /// is required for the callback to fire at all; pushed-vs-root is then
  /// told apart via `ModalRoute.isFirst` (unaffected by PopScope, unlike
  /// `Navigator.canPop`).
  Widget _backGuard(Widget child) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && mounted) _goBack();
        },
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final boot = ref.watch(bootProvider);
    final gateways = ref.watch(gatewaysProvider);
    final notesOn = boot.maybeWhen(data: (b) => b.config.orderNotesEnabled, orElse: () => true);
    final minOrder = boot.maybeWhen(data: (b) => b.store.minOrderAmount, orElse: () => 0.0);
    final currency = boot.maybeWhen(data: (b) => b.store.currencySymbol, orElse: () => 'تومان');
    final decimals = boot.maybeWhen(data: (b) => b.store.numDecimals, orElse: () => 0);
    final blocked = cart.subtotal < minOrder;

    if (!cart.loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (cart.items.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          leading: _backButton(),
          title: const Text('تسویه حساب'),
        ),
        body: _backGuard(
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('سبد خرید خالی است', textDirection: TextDirection.rtl),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => context.go('/catalog'),
                  child: const Text('رفتن به دسته‌بندی‌ها'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final selectedRate = _rates.where((r) => r.id == _shipMethod).firstOrNull;
    final total = cart.subtotal - (_couponInfo?.amount ?? 0) + (selectedRate?.cost ?? 0);

    return Scaffold(
      appBar: AppBar(
        leading: _backButton(),
        title: const Text('تسویه حساب محرمانه'),
      ),
      body: _backGuard(Directionality(
        textDirection: TextDirection.rtl,
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('اطلاعات صورتحساب و ارسال', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _field(_first, 'نام', validator: _req)),
                  const SizedBox(width: 8),
                  Expanded(child: _field(_last, 'نام خانوادگی', validator: _req)),
                ],
              ),
              _field(_phone, 'موبایل', keyboard: TextInputType.phone, validator: _phoneReq, autofill: const [AutofillHints.telephoneNumber], maxLength: 15),
              _field(_email, 'ایمیل (اختیاری)', keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email]),
              _field(_addr, 'آدرس', validator: _req, autofill: const [AutofillHints.streetAddressLine1]),
              Row(
                children: [
                  Expanded(child: _field(_city, 'شهر', validator: _req)),
                  const SizedBox(width: 8),
                  Expanded(child: _field(_post, 'کد پستی', validator: _postReq, keyboard: TextInputType.number, autofill: const [AutofillHints.postalCode], maxLength: 10)),
                ],
              ),
              Row(
                children: [
                  Expanded(child: _field(_state, 'استان')),
                  const SizedBox(width: 8),
                  Expanded(child: _field(_country, 'کشور (کد ۲ حرفی)')),
                ],
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('آدرس تحویل همان صورتحساب'),
                value: _copyShipping,
                onChanged: (v) => setState(() => _copyShipping = v ?? true),
              ),
              if (!_copyShipping) ...[
                const Text('آدرس تحویل', style: TextStyle(fontWeight: FontWeight.w700)),
                _field(_shipAddr, 'آدرس تحویل', validator: _req),
                Row(
                  children: [
                    Expanded(child: _field(_shipCity, 'شهر تحویل', validator: _req)),
                    const SizedBox(width: 8),
                    Expanded(child: _field(_shipPost, 'کد پستی', validator: _postReq, keyboard: TextInputType.number, maxLength: 10)),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              const Text('تحویل محرمانه', style: TextStyle(fontWeight: FontWeight.w700)),
              RadioGroup<DiscreetDelivery>(
                groupValue: _delivery,
                onChanged: (v) => setState(() => _delivery = v ?? DiscreetDelivery.locker),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile<DiscreetDelivery>(
                      title: Text(DiscreetDelivery.locker.label),
                      value: DiscreetDelivery.locker,
                    ),
                    RadioListTile<DiscreetDelivery>(
                      title: Text(DiscreetDelivery.courierNoLogo.label),
                      value: DiscreetDelivery.courierNoLogo,
                    ),
                    RadioListTile<DiscreetDelivery>(
                      title: Text(DiscreetDelivery.workAddress.label),
                      value: DiscreetDelivery.workAddress,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('هزینه ارسال', style: TextStyle(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  TextButton(onPressed: _loadingRates ? null : _previewRates, child: Text(_loadingRates ? '...' : 'محاسبه')),
                ],
              ),
              if (_ratesError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(_ratesError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              RadioGroup<String>(
                groupValue: _shipMethod,
                onChanged: (v) => setState(() => _shipMethod = v),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final r in _rates)
                      RadioListTile<String>(
                        title: Text(r.label.isNotEmpty ? r.label : r.id),
                        subtitle: Text(formatPrice(r.cost, currency: currency, decimals: decimals)),
                        value: r.id,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text('پرداخت', style: TextStyle(fontWeight: FontWeight.w700)),
              gateways.when(
                loading: () => const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator()),
                error: (e, _) => Text(
                  e is AppError && e.isDisabled ? 'پرداخت فعلاً غیرفعال است' : 'خطا در بارگذاری روش‌های پرداخت',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('روش پرداختی در دسترس نیست', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        TextButton(onPressed: () => ref.invalidate(gatewaysProvider), child: const Text('تلاش مجدد')),
                      ],
                    );
                  }
                  return DropdownButtonFormField<String>(
                    initialValue: _gateway,
                    items: list.map((g) => DropdownMenuItem(value: g.id, child: Text(g.title.isNotEmpty ? g.title : g.id))).toList(),
                    onChanged: (v) => setState(() => _gateway = v),
                    decoration: const InputDecoration(labelText: 'روش پرداخت'),
                    validator: (v) => v == null ? 'انتخاب کنید' : null,
                  );
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _field(_coupon, 'کد تخفیف (اختیاری)')),
                  const SizedBox(width: 8),
                  ElevatedButton(onPressed: _validateCoupon, child: const Text('اعمال')),
                ],
              ),
              if (_couponError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(_couponError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              if (_couponInfo != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('تخفیف: ${formatPrice(_couponInfo!.amount, currency: currency, decimals: decimals)}',
                      style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
                ),
              if (notesOn) ...[
                const SizedBox(height: 8),
                _field(_note, 'توضیح سفارش (اختیاری)', maxLines: 2),
              ],
              const Divider(height: 32),
              Text('جمع سبد: ${formatPrice(cart.subtotal, currency: currency, decimals: decimals)}'),
              if (_couponInfo != null)
                Text('تخفیف: -${formatPrice(_couponInfo!.amount, currency: currency, decimals: decimals)}',
                    style: const TextStyle(color: Colors.green)),
              Text('ارسال: ${formatPrice(selectedRate?.cost ?? 0, currency: currency, decimals: decimals)}'),
              Text(
                'قابل پرداخت: ${formatPrice(total, currency: currency, decimals: decimals)}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              if (blocked)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'حداقل مبلغ سفارش ${formatPrice(minOrder, currency: currency, decimals: decimals)} است',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              if (_submitError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_submitError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: StyledButton(
                  label: _submitting
                      ? 'در حال ثبت...'
                      : 'ثبت سفارش — ${formatPrice(total, currency: currency, decimals: decimals)}',
                  fontSize: 14,
                  loading: _submitting,
                  onPressed: (_submitting || blocked) ? null : _submit,
                ),
              ),
            ],
          ),
        ),
      )),
    );
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'الزامی' : null;

  String? _phoneReq(String? v) {
    if (v == null || v.trim().isEmpty) return 'الزامی';
    final t = v.trim().replaceAll(RegExp(r'[\s\-()]'), '');
    // Accept Iranian 09... (10 digits) or E.164 +... (7-15 digits).
    if (RegExp(r'^09\d{9}$').hasMatch(t)) return null;
    if (RegExp(r'^\+?[1-9]\d{6,14}$').hasMatch(t)) return null;
    return 'موبایل معتبر وارد کنید (09... یا +...)';
  }

  String? _postReq(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    if (!RegExp(r'^\d{10}$').hasMatch(v.trim())) return 'کد پستی ۱۰ رقمی';
    return null;
  }

  Widget _field(TextEditingController c, String label,
      {String? Function(String?)? validator,
      TextInputType? keyboard,
      int maxLines = 1,
      Iterable<String>? autofill,
      int? maxLength}) {
    final demoStyle =
        kDemoMode ? ref.watch(inputStyleProvider) : InputStyleX.fromName(ref.watch(bootProvider).maybeWhen(data: (b) => b.config.appearance.inputStyle, orElse: () => null));
    final demoStyled = demoStyle != InputStyle.current;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: StyledField.wrap(
        demoStyle,
        TextFormField(
          controller: c,
          validator: validator,
          keyboardType: keyboard,
          maxLines: maxLines,
          autofillHints: autofill,
          maxLength: maxLength,
          style: demoStyled ? StyledField.textStyle(demoStyle) : null,
          cursorColor: demoStyled
              ? StyledField.cursorColor(demoStyle)
              : null,
          decoration: demoStyled
              ? StyledField.decoration(demoStyle,
                  label: label, hint: label)
              : InputDecoration(
                  labelText: label,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  isDense: true,
                  counterText: '',
                  errorStyle: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                  errorMaxLines: 2,
                ),
        ),
      ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}