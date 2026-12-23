import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/demo_config.dart';
import '../providers/app_providers.dart';
import '../services/app_lock_service.dart';
import '../widgets/demo_image.dart';
import '../widgets/home_styles/home_content.dart';
import '../widgets/home_styles/home_style.dart';
import '../widgets/home_styles/home_style_homes.dart';
import '../widgets/home_styles/home_style_switcher.dart';

/// Home / Landing (Issue #2 Step 2).
/// Driven by GET /landing + GET /store + GET /config - no app change needed
/// when WP Landing settings change. Preserves discreet entry + app-privacy.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _lock = AppLockService();
  bool _noPreview = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final n = await _lock.isNoPreviewEnabled();
    if (!mounted) return;
    setState(() {
      _noPreview = n;
    });
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final boot = ref.watch(bootProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(bootProvider);
        ref.invalidate(meProvider);
        await ref.read(bootProvider.future);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            me.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => Text(
                'خطا در بارگذاری حساب — برای تلاش مجدد بکشید',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontSize: 12, color: Theme.of(context).colorScheme.error),
              ),
              data: (u) => Text(
                'خوش آمدید ${u?.displayName ?? u?.username ?? ''}',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                textDirection: TextDirection.rtl,
              ),
            ),
            const SizedBox(height: 16),
            boot.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'فروشگاه موقتاً در دسترس نیست',
                      textDirection: TextDirection.rtl,
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => ref.invalidate(bootProvider),
                      child: const Text('تلاش مجدد'),
                    ),
                  ],
                ),
              ),
              data: (b) {
                // Demo builds: live switcher wins. Real builds: the home
                // style chosen on the server (GET /config appearance).
                final style = kDemoMode
                    ? ref.watch(homeStyleProvider)
                    : HomeStyleX.fromName(b.config.appearance.homeStyle);
                if (style != HomeStyle.current) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (kDemoMode) ...[
                        const HomeStyleSwitcher(),
                        const SizedBox(height: 8),
                        Consumer(builder: (context, ref, _) {
                          final d = ref.watch(discountProvider(248000));
                          return d.maybeWhen(
                            data: (v) => (v == null || v.label.isEmpty)
                                ? const SizedBox.shrink()
                                : _discountPill(v.label),
                            orElse: () => const SizedBox.shrink(),
                          );
                        }),
                      ],
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        child: HomeStyleBody(
                          key: ValueKey(style),
                          content: HomeContent.fromLanding(b.landing),
                          style: style,
                        ),
                      ),
                    ],
                  );
                }
                return _landingBody(b.landing, b.store.currencySymbol);
              },
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.go('/checkout'),
                icon: const Icon(Icons.lock_outline),
                label: const Text('تسویه حساب محرمانه'),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('اعلان بدون پیش‌نمایش',
                  textDirection: TextDirection.rtl),
              subtitle: Text('متن پیام بدون نام محصول',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
              value: _noPreview,
              onChanged: (v) async {
                await _lock.setNoPreviewEnabled(v);
                if (!mounted) return;
                setState(() => _noPreview = v);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _discountPill(String label) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.green.withValues(alpha: 0.08),
      ),
      child:
          Text(label, style: const TextStyle(color: Colors.green)),
    );
  }

  Widget _landingBody(dynamic landing, String currency) {
    final featured = landing.featured as List;
    final categories = landing.categories as List;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero - WP-driven
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(landing.heroTitle,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(landing.heroSubtitle,
                      style: TextStyle(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                  if ((landing.heroImage as String).isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 160,
                      width: double.infinity,
                      child: DemoImage(
                        url: landing.heroImage as String,
                        borderRadius: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.go('/catalog'),
                    child: Text(landing.ctaText as String),
                  ),
                ],
              ),
            ),
          ),
          // App-discount banner helper
          Consumer(builder: (context, ref, _) {
            final d = ref.watch(discountProvider(248000));
            return d.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (v) => (v == null || v.label.isEmpty)
                  ? const SizedBox.shrink()
                  : Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.green.withValues(alpha: 0.08),
                      ),
                      child: Text(v.label,
                          style: const TextStyle(color: Colors.green)),
                    ),
            );
          }),
          if (landing.showCategories && categories.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('دسته‌بندی‌ها',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final c = categories[i] as Map;
                  return ActionChip(
                    label: Text('${c['name'] ?? ''}'),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                    onPressed: () => context.go('/catalog'),
                  );
                },
              ),
            ),
          ],
          if (landing.showFeatured) ...[
            const SizedBox(height: 16),
            const Text('پیشنهاد ویژه',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (featured.isEmpty)
              Text('محصولی برای نمایش نیست',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant))
            else
              SizedBox(
                height: 180,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: featured.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final p = featured[i] as Map;
                    final img = (p['image'] ?? p['images'])?.toString() ?? '';
                    final pid = p['id'];
                    return SizedBox(
                      width: 140,
                      child: InkWell(
                        onTap: pid != null
                            ? () => context.push('/product/$pid')
                            : null,
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: img.isNotEmpty
                                    ? DemoImage(url: img, borderRadius: 0)
                                    : const Icon(Icons.image),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: Text('${p['name'] ?? ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
          if (landing.showBestsellers)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text('پرفروش‌ترین‌ها (به‌زودی)',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ),
          if (landing.showNewArrivals)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('جدیدترین‌ها (به‌زودی)',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ),
        ],
      ),
    );
  }
}
