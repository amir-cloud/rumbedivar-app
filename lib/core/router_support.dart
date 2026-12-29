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

/// Back-navigation helpers for top-level detail pages.
///
/// Pages like product/order/blog detail are normally *pushed*, but can also
/// be reached as the first route (deep link, `go()`), where the system back
/// button would exit the app. [BackFallbackScope] intercepts system back
/// in that case and lands on a sensible parent; app-bar back buttons use
/// [popOrGo] for the same decision. The pushed-vs-root check goes through
/// `ModalRoute.isFirst` because `Navigator.canPop()` is suppressed by any
/// `PopScope(canPop: false)` in the subtree.
extension BackNavigationX on BuildContext {
  /// True when this route sits above another route (i.e. it was pushed).
  bool get isPushedRoute {
    final route = ModalRoute.of(this);
    return route != null && !route.isFirst;
  }

  /// Pop when pushed, otherwise replace the stack with [fallback].
  void popOrGo(String fallback) {
    if (isPushedRoute) {
      Navigator.of(this).pop();
    } else {
      go(fallback);
    }
  }
}

/// Guards system back on a top-level page: pops when pushed, otherwise
/// navigates to [fallback] instead of exiting the app.
class BackFallbackScope extends StatelessWidget {
  const BackFallbackScope({super.key, required this.fallback, required this.child});

  final String fallback;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.popOrGo(fallback);
      },
      child: child,
    );
  }
}

/// Global singleton so login/logout can refresh go_router redirect.
/// Demo-aware: in DEMO_MODE the router boots from the in-memory demo token
/// store, never a stale prod token left in secure storage.
final appAuthState =
    AuthState(kDemoMode ? DemoAuthService() : AuthService());