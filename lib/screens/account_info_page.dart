import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/demo_config.dart';
import '../core/app_error.dart';
import '../models/customer.dart';
import '../providers/app_providers.dart';
import '../widgets/button_styles/button_style_switcher.dart';
import '../widgets/button_styles/styled_button.dart';
import '../widgets/input_styles/input_style.dart';
import '../widgets/input_styles/input_style_switcher.dart';
import '../widgets/input_styles/styled_field.dart';

/// Account information form: GET/PUT /customer (moved from Profile).
class AccountInfoPage extends ConsumerStatefulWidget {
  const AccountInfoPage({super.key});

  @override
  ConsumerState<AccountInfoPage> createState() => _AccountInfoPageState();
}

class _AccountInfoPageState extends ConsumerState<AccountInfoPage> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _nationalCode = TextEditingController();
  final _birthYear = TextEditingController();
  final _birthMonth = TextEditingController();
  final _birthDay = TextEditingController();
  bool _init = false;
  bool _saving = false;
  String? _msg;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _phone.dispose();
    _nationalCode.dispose();
    _birthYear.dispose();
    _birthMonth.dispose();
    _birthDay.dispose();
    super.dispose();
  }

  void _fill(Customer c) {
    if (_init) return;
    _init = true;
    _first.text = c.firstName;
    _last.text = c.lastName;
    _email.text = c.email;
    _phone.text = c.phone;
    _nationalCode.text = c.nationalCode;
    final parts = _toLatinDigits(c.birthDate).split(RegExp(r'[/\-]'));
    if (parts.length == 3) {
      _birthYear.text = parts[0];
      _birthMonth.text = parts[1];
      _birthDay.text = parts[2];
    }
  }

  String _combinedBirthDate() {
    final y = _toLatinDigits(_birthYear.text.trim());
    final m = _toLatinDigits(_birthMonth.text.trim());
    final d = _toLatinDigits(_birthDay.text.trim());
    if (y.isEmpty && m.isEmpty && d.isEmpty) return '';
    return '$y/${m.padLeft(2, '0')}/${d.padLeft(2, '0')}';
  }

  static String _toLatinDigits(String s) => s.replaceAllMapped(
        RegExp(r'[۰-۹]'),
        (m) => '${'۰۱۲۳۴۵۶۷۸۹'.indexOf(m[0]!)}',
      );

  Future<void> _save(int id, String username) async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _msg = null;
    });
    try {
      final updated = await ref.read(customerServiceProvider).updateCustomer(
          Customer(
              id: id,
              username: username,
              firstName: _first.text.trim(),
              lastName: _last.text.trim(),
              email: _email.text.trim(),
              phone: _phone.text.trim(),
              nationalCode: _toLatinDigits(_nationalCode.text.trim()),
              birthDate: _combinedBirthDate()));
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
          final scheme = Theme.of(context).colorScheme;
          return Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('نام کاربری: ${c.username}',
                    style: TextStyle(color: scheme.onSurfaceVariant)),
                if (kDemoMode) ...[
                  const SizedBox(height: 8),
                  const InputStyleSwitcher(),
                  const SizedBox(height: 8),
                  const AppButtonStyleSwitcher(),
                ],
                const SizedBox(height: 12),
                const Text('اطلاعات شناسایی',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _field(_first, 'نام'),
                _field(_last, 'نام خانوادگی'),
                _field(_nationalCode, 'کد ملی',
                    keyboard: TextInputType.number,
                    validator: (v) {
                      final t = _toLatinDigits((v ?? '').trim());
                      if (t.isEmpty) return null;
                      return RegExp(r'^\d{10}$').hasMatch(t)
                          ? null
                          : 'کد ملی باید ۱۰ رقم باشد';
                    }),
                Text('تاریخ تولد',
                    style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant)),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _field(_birthYear, 'سال',
                          keyboard: TextInputType.number,
                          validator: (v) {
                            final t = _toLatinDigits((v ?? '').trim());
                            final any = [
                              _birthYear.text,
                              _birthMonth.text,
                              _birthDay.text,
                            ].any((s) => s.trim().isNotEmpty);
                            if (!any) return null;
                            if (t.isEmpty) return 'سال را وارد کنید';
                            return RegExp(r'^\d{4}$').hasMatch(t)
                                ? null
                                : 'سال ۴ رقمی وارد کنید';
                          }),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _field(_birthMonth, 'ماه',
                          keyboard: TextInputType.number,
                          validator: (v) {
                            final t = _toLatinDigits((v ?? '').trim());
                            final any = [
                              _birthYear.text,
                              _birthMonth.text,
                              _birthDay.text,
                            ].any((s) => s.trim().isNotEmpty);
                            if (!any) return null;
                            if (t.isEmpty) return 'ماه را وارد کنید';
                            final n = int.tryParse(t);
                            return (n != null && n >= 1 && n <= 12)
                                ? null
                                : 'ماه معتبر نیست';
                          }),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _field(_birthDay, 'روز',
                          keyboard: TextInputType.number,
                          validator: (v) {
                            final t = _toLatinDigits((v ?? '').trim());
                            final any = [
                              _birthYear.text,
                              _birthMonth.text,
                              _birthDay.text,
                            ].any((s) => s.trim().isNotEmpty);
                            if (!any) return null;
                            if (t.isEmpty) return 'روز را وارد کنید';
                            final n = int.tryParse(t);
                            return (n != null && n >= 1 && n <= 31)
                                ? null
                                : 'روز معتبر نیست';
                          }),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('اطلاعات تماس',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _field(_phone, 'موبایل',
                    keyboard: TextInputType.phone,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'الزامی';
                      final t = v.trim().replaceAll(RegExp(r'[\s\-()]'), '');
                      if (RegExp(r'^09\d{9}$').hasMatch(t)) return null;
                      if (RegExp(r'^\+?[1-9]\d{6,14}$').hasMatch(t)) {
                        return null;
                      }
                      return 'موبایل معتبر وارد کنید (09... یا +...)';
                    }),
                _field(_email, 'ایمیل',
                    keyboard: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'الزامی';
                      if (!v.contains('@')) return 'ایمیل معتبر وارد کنید';
                      return null;
                    }),
                if (_msg != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _msg!,
                      style: TextStyle(
                        color: _msg == 'ذخیره شد'
                            ? Colors.green.shade700
                            : scheme.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                SizedBox(
                  height: 48,
                  child: StyledButton(
                    label: _saving ? 'در حال ذخیره...' : 'ذخیره',
                    fontSize: 14,
                    loading: _saving,
                    onPressed:
                        _saving ? null : () => _save(c.id, c.username),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _field(TextEditingController c, String label,
      {TextInputType? keyboard, String? Function(String?)? validator}) {
    final demoStyle = kDemoMode
        ? ref.watch(inputStyleProvider)
        : InputStyleX.fromName(ref.watch(bootProvider).maybeWhen(
            data: (b) => b.config.appearance.inputStyle,
            orElse: () => null));
    final demoStyled = demoStyle != InputStyle.current;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: StyledField.wrap(
        demoStyle,
        TextFormField(
          controller: c,
          keyboardType: keyboard,
          validator: validator ??
              (v) => (v == null || v.trim().isEmpty) ? 'الزامی' : null,
          style: demoStyled ? StyledField.textStyle(demoStyle) : null,
          cursorColor:
              demoStyled ? StyledField.cursorColor(demoStyle) : null,
          decoration: demoStyled
              ? StyledField.decoration(demoStyle,
                  label: label, hint: label)
              : InputDecoration(
                  labelText: label,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
        ),
      ),
    );
  }
}
