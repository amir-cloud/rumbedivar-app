import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// Bottom-tab roots: reached via `go()` with an empty back stack, so the
/// system back button would otherwise exit the app on the first press.
const _tabRoots = {'/home', '/catalog', '/search', '/cart', '/profile'};

/// Back-button policy for the main shell:
///
/// - tab root other than Home → navigate Home (category pages → Catalog)
/// - Home → first press shows a hint, second press within [_window] exits
/// - anywhere else → normal pop (handled by the navigator, `didPop`)
///
/// `PopScope.canPop` is only disabled on tab roots so pushed sub-pages
/// (profile info, addresses, notifications, …) keep their normal back
/// behavior and `Navigator.canPop` stays truthful for app-bar buttons.
class ExitConfirmScope extends StatefulWidget {
  const ExitConfirmScope({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const Duration window = Duration(seconds: 2);
  static const String exitHint = 'برای خروج، دوباره دکمه بازگشت را فشار دهید';

  @override
  State<ExitConfirmScope> createState() => _ExitConfirmScopeState();
}

class _ExitConfirmScopeState extends State<ExitConfirmScope> {
  DateTime? _lastBackAt;

  void _handlePop(bool didPop) {
    if (didPop) return;
    final loc = widget.location;
    if (loc != '/home') {
      _lastBackAt = null;
      context.go(loc.startsWith('/category/') ? '/catalog' : '/home');
      return;
    }
    final now = DateTime.now();
    final last = _lastBackAt;
    if (last != null && now.difference(last) <= ExitConfirmScope.window) {
      SystemNavigator.pop();
      return;
    }
    _lastBackAt = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(ExitConfirmScope.exitHint),
          duration: ExitConfirmScope.window,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_tabRoots.contains(widget.location),
      onPopInvokedWithResult: (didPop, _) => _handlePop(didPop),
      child: widget.child,
    );
  }
}
