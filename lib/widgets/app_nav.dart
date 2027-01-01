import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/page_transitions.dart';
import '../models/store_config.dart';
import '../providers/app_providers.dart';
import '../theme/negarshop_theme.dart';

void _showSupportMenu(BuildContext context, SupportConfig support) {
  final phone = support.whatsappNumber.replaceAll(RegExp(r'\D'), '');
  final chatUri = Uri.tryParse(support.chatUrl);
  final options = <Widget>[];

  if (support.faqEnabled) {
    options.add(
      ListTile(
        leading: const Icon(Icons.help_outline),
        title: const Text('پرسش‌های متداول'),
        onTap: () {
          Navigator.of(context).pop();
          GoRouter.of(context).go('/profile/reviews-qa');
        },
      ),
    );
  }
  if (support.whatsappEnabled && phone.isNotEmpty) {
    final whatsappUri = Uri.https('wa.me', '/$phone');
    options.add(
      ListTile(
        leading: const Icon(Icons.chat, color: Color(0xFF25D366)),
        title: const Text('واتساپ'),
        onTap: () {
          Navigator.of(context).pop();
          _openSupportLink(context, whatsappUri);
        },
      ),
    );
  }
  if (support.chatEnabled &&
      chatUri != null &&
      (chatUri.scheme == 'https' || chatUri.scheme == 'http') &&
      chatUri.host.isNotEmpty) {
    options.add(
      ListTile(
        leading: const Icon(Icons.chat_bubble_outline),
        title: Text(support.chatTitle),
        onTap: () {
          Navigator.of(context).pop();
          _openSupportLink(context, chatUri);
        },
      ),
    );
  }

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'راه‌های پشتیبانی',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (options.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('روش پشتیبانی هنوز تنظیم نشده است'),
                )
              else
                ...options,
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _openSupportLink(BuildContext context, Uri uri) async {
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    opened = false;
  } on MissingPluginException {
    opened = false;
  }
  if (!context.mounted || opened) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('امکان باز کردن این گزینه وجود ندارد')),
  );
}

/// Bottom nav derived from GET /config api toggles (Issue #2 Step 7).
/// A destination hides only when the server explicitly disables its key
/// (403 endpoint_disabled yields the same friendly message in-page).
class AppBottomNav extends ConsumerWidget {
  const AppBottomNav({super.key, this.current});
  final String? current;

  static const _catalogKeys = [
    'products',
    'product_get',
    'catalog',
    'product_categories'
  ];
  static const _checkoutKeys = ['checkout', 'orders_create', 'cart'];
  static const _profileKeys = ['customer', 'customer_get', 'me'];

  bool _visible(Map<String, bool> toggles, List<String> keys) {
    for (final k in keys) {
      if (toggles[k] == false) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = current ?? GoRouterState.of(context).uri.path;
    final boot = ref.watch(bootProvider);
    final toggles = boot.maybeWhen(
        data: (b) => b.config.apiToggles,
        orElse: () => const <String, bool>{});
    final support = boot.maybeWhen(
      data: (b) => b.config.support,
      orElse: () => const SupportConfig(),
    );
    final items = <({String route, IconData icon, String label})>[
      (route: '/home', icon: Icons.home_outlined, label: 'خانه'),
      if (_visible(toggles, _catalogKeys))
        (route: '/catalog', icon: Icons.grid_view_outlined, label: 'دسته‌بندی‌ها'),
      if (_visible(toggles, _checkoutKeys))
        (route: '/cart', icon: Icons.shopping_cart_outlined, label: 'سبد'),
      if (_visible(toggles, _profileKeys))
        (route: '/profile', icon: Icons.person_outline, label: 'پروفایل'),
    ];
    if (items.length < 2) return const SizedBox.shrink();
    var effectiveLocation = location;
    if (effectiveLocation == '/orders') effectiveLocation = '/profile';
    if (effectiveLocation == '/notifications') effectiveLocation = '/home';
    if (effectiveLocation.startsWith('/category/')) effectiveLocation = '/catalog';
    var index = items.indexWhere((e) => e.route == effectiveLocation);
    if (index < 0) index = 0;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  key: const ValueKey('app-bottom-nav-main'),
                  height: 80,
                  child: Material(
                    color: Colors.white,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: BottomNavigationBar(
                      currentIndex: index,
                      type: BottomNavigationBarType.fixed,
                      showSelectedLabels: false,
                      showUnselectedLabels: false,
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      onTap: (i) {
                        // Tabs are laid out RTL (index 0 sits at the visual right), so
                        // mirror to visual order: a tap left of the active tab pulls the
                        // next page in from the left, a tap right slides it from the right.
                        final n = items.length;
                        PageTransitionTracker.instance.setTabDirection(
                          fromIndex: n - 1 - index,
                          toIndex: n - 1 - i,
                        );
                        context.go(items[i].route);
                      },
                      items: items
                          .map((e) => BottomNavigationBarItem(
                              icon: Icon(e.icon), label: e.label))
                          .toList(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                key: const ValueKey('app-bottom-nav-support'),
                width: 80,
                height: 80,
                child: Material(
                  color: NegarColors.brand,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Tooltip(
                    message: 'پشتیبانی',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => _showSupportMenu(context, support),
                      child: const Center(
                        child: Icon(
                          Icons.support_agent,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
