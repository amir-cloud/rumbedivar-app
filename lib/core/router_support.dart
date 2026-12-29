import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../config/demo_config.dart';
import '../demo/demo_services.dart';
import '../services/auth_service.dart';

class FriendlyErrorPage extends StatelessWidget {
  const FriendlyErrorPage({super.key, required this.message, this.code});
  final String message;
  final String? code;

  @override
  Widget build(BuildContext context) {
    final fa = switch (code) {
      'endpoint_disabled' => 'این بخش فعلاً غیرفعال است',
      'wc_inactive' => 'فروشگاه در دسترس نیست',
      'not_found' => 'موردی یافت نشد',
      'unauthorized' => 'نشست منقضی شده — لطفاً دوباره وارد شوید',
      'network' => 'خطا در اتصال — اتصال اینترنت را بررسی کنید',
      _ => message.startsWith('AppError') || message.contains('Exception')
          ? 'خطایی رخ داد — لطفاً دوباره تلاش کنید'
          : message,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('خطا')),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(fa, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton(
                      onPressed: () => context.go('/home'),
                      child: const Text('بازگشت به خانه'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                      child: const Text('تلاش مجدد'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Minimal auth state for router redirect (Step 0).
class AuthState extends ChangeNotifier {
  AuthState(this._auth);
  final AuthService _auth;
  String? _token;
  bool _ready = false;

  bool get ready => _ready;
  bool get loggedIn => _token != null && _token!.isNotEmpty;

  Future<void> boot() async {
    _token = await _auth.getToken();
    _ready = true;
    notifyListeners();
  }

  /// For tests: mark auth resolution complete without reading storage.
  void markReady({String? token}) {
    _token = token;
    _ready = true;
    notifyListeners();
  }

  void setToken(String? t) {
    _token = t;
    notifyListeners();
  }
}

/// Global singleton so login/logout can refresh go_router redirect.
/// Demo-aware: in DEMO_MODE the router boots from the in-memory demo token
/// store, never a stale prod token left in secure storage.
final appAuthState =
    AuthState(kDemoMode ? DemoAuthService() : AuthService());