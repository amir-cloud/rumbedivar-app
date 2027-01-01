import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/demo_config.dart';
import '../core/app_error.dart';
import '../core/router_support.dart';
import '../providers/app_providers.dart';
import '../widgets/button_styles/styled_button.dart';
import '../widgets/input_styles/input_style.dart';
import '../widgets/input_styles/styled_field.dart';

/// Register via OTP only: phone → SMS code → verify (backend auto-creates
/// the account on first verify when otp_auto_register is on).
/// Gated by enable_registration / 403 registration_disabled.
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();

  bool _sent = false;
  bool _loading = false;
  String? _error;
  String? _devCode;
  int _resendIn = 0;

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  /// Demo input-style override (real builds always return current).
  InputStyle _demoStyle() =>
      kDemoMode ? ref.watch(inputStyleProvider) : InputStyleX.fromName(ref.watch(bootProvider).maybeWhen(data: (b) => b.config.appearance.inputStyle, orElse: () => null));

  String? _phoneError(String v) {
    final t = v.trim().replaceAll(RegExp(r'[\s\-()]'), '');
    if (t.isEmpty) return 'شماره موبایل را وارد کنید';
    if (RegExp(r'^09\d{9}$').hasMatch(t)) return null;
    if (RegExp(r'^\+?[1-9]\d{6,14}$').hasMatch(t)) return null;
    return 'موبایل معتبر وارد کنید (09... یا +...)';
  }

  Future<void> _request() async {
    final err = _phoneError(_phoneController.text);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final r = await ref
        .read(authServiceProvider)
        .requestOtp(_phoneController.text.trim());
    if (!mounted) return;
    setState(() => _loading = false);
    if (r.success) {
      setState(() {
        _sent = true;
        _devCode = r.devCode;
        _resendIn = r.resendIn;
      });
    } else {
      setState(() => _error = r.error ?? 'ارسال کد ناموفق بود');
    }
  }

  Future<void> _verify() async {
    if (_codeController.text.trim().isEmpty) {
      setState(() => _error = 'کد تأیید را وارد کنید');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final r = await ref.read(authServiceProvider).verifyOtp(
          _phoneController.text.trim(),
          _codeController.text.trim(),
        );
    if (!mounted) return;
    setState(() => _loading = false);
    if (r.success) {
      final token = await ref.read(authServiceProvider).getToken();
      appAuthState.setToken(token);
      if (!mounted) return;
      context.go('/home');
    } else {
      setState(() => _error = r.error ?? 'کد تأیید نامعتبر است');
    }
  }

  @override
  Widget build(BuildContext context) {
    final boot = ref.watch(bootProvider);
    return SafeArea(
      child: boot.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: Colors.white)),
        error: (e, _) {
          if (e is AppError && e.isDisabled) {
            return _messageBody('ثبت‌نام فعلاً غیرفعال است');
          }
          return _formBody();
        },
        data: (b) {
          if (!b.config.enableRegistration) {
            return _messageBody('ثبت‌نام فعلاً غیرفعال است');
          }
          return _formBody();
        },
      ),
    );
  }

  Widget _messageBody(String message) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: Image.asset('assets/images/logo.png',
                        fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  message,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => context.popOrGo('/login'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: const Text('بازگشت به ورود'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _formBody() {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Center(
      child: SingleChildScrollView(
        padding:
            EdgeInsets.fromLTRB(20, 24, 20, 24 + bottomInset),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: Image.asset('assets/images/logo.png',
                        fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'ایجاد حساب کاربری',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 6),
                Text(
                  _sent
                      ? 'کد ارسال‌شده را وارد کنید تا حساب شما ساخته شود'
                      : 'شماره موبایل را وارد کنید تا کد ثبت‌نام پیامک شود',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                if (_error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.white),
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                StyledField.wrap(
                  _demoStyle(),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    style: _demoStyle() != InputStyle.current
                        ? StyledField.textStyle(_demoStyle())
                        : const TextStyle(color: Colors.white),
                    cursorColor: _demoStyle() != InputStyle.current
                        ? StyledField.cursorColor(_demoStyle())
                        : null,
                    decoration:
                        _inputDecoration('موبایل', Icons.phone_outlined),
                    enabled: !_sent,
                  ),
                ),
                const SizedBox(height: 12),
                if (_sent) ...[
                  StyledField.wrap(
                    _demoStyle(),
                    TextField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      textDirection: TextDirection.ltr,
                      style: _demoStyle() != InputStyle.current
                          ? StyledField.textStyle(_demoStyle())
                          : const TextStyle(color: Colors.white),
                      cursorColor: _demoStyle() != InputStyle.current
                          ? StyledField.cursorColor(_demoStyle())
                          : null,
                      decoration:
                          _inputDecoration('کد تأیید', Icons.sms_outlined),
                      onSubmitted: (_) => _verify(),
                    ),
                  ),
                  if (_devCode != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('کد توسعه: $_devCode',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              color:
                                  Colors.white.withValues(alpha: 0.85))),
                    ),
                  const SizedBox(height: 12),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: StyledButton(
                    label: _sent ? 'تأیید و ایجاد حساب' : 'ارسال کد',
                    light: true,
                    loading: _loading,
                    onPressed:
                        _loading ? null : (_sent ? _verify : _request),
                  ),
                ),
                if (_sent && _resendIn > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'ارسال مجدد تا $_resendIn ثانیه',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                        child: Divider(
                            color: Colors.white.withValues(alpha: 0.35))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'یا',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 13),
                      ),
                    ),
                    Expanded(
                        child: Divider(
                            color: Colors.white.withValues(alpha: 0.35))),
                  ],
                ),
                const SizedBox(height: 16),
                if (_sent) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _loading
                          ? null
                          : () => setState(() {
                                _sent = false;
                                _codeController.clear();
                                _devCode = null;
                              }),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.7),
                            width: 1.4),
                        backgroundColor:
                            Colors.white.withValues(alpha: 0.06),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text(
                        'تغییر شماره',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => context.popOrGo('/login'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.7),
                          width: 1.4),
                      backgroundColor:
                          Colors.white.withValues(alpha: 0.06),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text(
                      'ورود به حساب',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    final s = _demoStyle();
    if (s != InputStyle.current) {
      return StyledField.decoration(s, label: label, hint: label, icon: icon);
    }
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.95)),
      floatingLabelStyle: const TextStyle(color: Colors.white),
      prefixIcon: Icon(icon, color: Colors.black),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      errorStyle: const TextStyle(
        color: Color(0xFFFFF1F1),
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        height: 1.3,
      ),
      errorMaxLines: 2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: Colors.white, width: 1.4),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
      ),
    );
  }
}
