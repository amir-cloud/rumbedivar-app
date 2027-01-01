import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_error.dart';
import '../core/persian_date.dart';
import '../models/landing.dart';
import '../models/loyalty.dart';
import '../providers/app_providers.dart';
import '../theme/negarshop_theme.dart';
import '../widgets/home_slider.dart';
import '../widgets/price.dart';
import '../widgets/skeleton.dart';

/// Customer club page: points balance, earn-points missions
/// («کسب امتیاز»), rewards («دریافت جایزه»), my discount codes
/// («کدهای تخفیف من») and points history («تاریخچه امتیازات»).
/// Data comes from GET /loyalty; claim/redeem return the full
/// updated summary, so the page re-renders from one payload.
class LoyaltyClubPage extends ConsumerStatefulWidget {
  const LoyaltyClubPage({super.key});

  @override
  ConsumerState<LoyaltyClubPage> createState() => _LoyaltyClubPageState();
}

class _LoyaltyClubPageState extends ConsumerState<LoyaltyClubPage> {
  String? _busyId;

  String _errorText(Object error) =>
      error is AppError ? error.message : 'خطا در بارگذاری اطلاعات باشگاه';

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, textDirection: TextDirection.rtl)),
    );
  }

  Future<void> _openLink(String link) async {
    final target = resolveSlideLink(HomeSlide(url: link));
    switch (target.kind) {
      case SlideLinkKind.none:
        return;
      case SlideLinkKind.internal:
        context.push(target.value);
        return;
      case SlideLinkKind.external:
        final uri = Uri.tryParse(target.value);
        if (uri == null) return;
        var opened = false;
        try {
          opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (_) {
          opened = false;
        }
        if (!mounted || opened) return;
        _snack('لینک قابل باز شدن نیست');
    }
  }

  Future<void> _claimMission(LoyaltyMission mission) async {
    if (_busyId != null || mission.isClaimed) return;
    setState(() => _busyId = mission.id);
    try {
      await ref.read(loyaltyProvider.notifier).claimMission(mission.id);
      _snack('امتیاز ماموریت دریافت شد');
    } catch (e) {
      _snack(_errorText(e));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _redeemReward(LoyaltyReward reward, int balance) async {
    if (_busyId != null || !reward.canAfford(balance)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('دریافت جایزه'),
        content: Text(
          '«${reward.title}» را با ${formatPrice(reward.pointsCost)} امتیاز '
          'دریافت می‌کنید؟\nموجودی شما پس از دریافت: '
          '${formatPrice(balance - reward.pointsCost)} امتیاز',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('دریافت جایزه'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busyId = reward.id);
    try {
      await ref.read(loyaltyProvider.notifier).redeemReward(reward.id);
      _snack('جایزه دریافت شد! کد تخفیف در بخش «کدهای تخفیف من» اضافه شد');
    } catch (e) {
      _snack(_errorText(e));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _copyCode(String code) async {
    try {
      await Clipboard.setData(
        ClipboardData(text: code),
      ).timeout(const Duration(seconds: 1));
    } catch (_) {
      // Clipboard unavailable or slow; the code stays visible for
      // manual copy and the feedback below must not hang on it.
    }
    _snack('کد تخفیف کپی شد');
  }

  IconData _iconFor(String name, {required IconData fallback}) {
    switch (name.trim().toLowerCase()) {
      case 'profile':
      case 'person':
        return Icons.person_outline;
      case 'order':
      case 'shop':
      case 'cart':
        return Icons.shopping_bag_outlined;
      case 'review':
      case 'comment':
        return Icons.rate_review_outlined;
      case 'gift':
      case 'present':
        return Icons.redeem_outlined;
      case 'percent':
      case 'discount':
        return Icons.percent;
      case 'shipping':
      case 'truck':
        return Icons.local_shipping_outlined;
      case 'spend':
      case 'money':
        return Icons.payments_outlined;
      case 'star':
        return Icons.star_outline;
      case 'welcome':
        return Icons.waving_hand_outlined;
      default:
        return fallback;
    }
  }

  String _discountLabel({
    required String label,
    required String discountType,
    required double amount,
    required bool freeShipping,
    required String currency,
  }) {
    if (label.trim().isNotEmpty) return label.trim();
    if (freeShipping || discountType == 'free_shipping') return 'ارسال رایگان';
    if (amount <= 0) return '';
    if (discountType == 'percent') {
      return '${formatPrice(amount)}٪ تخفیف';
    }
    return '${formatPrice(amount, currency: currency)} تخفیف';
  }

  Widget _sectionHeader(BuildContext context, IconData icon, String title) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: Colors.black),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _pointsChip(BuildContext context, int points) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '+${formatPrice(points)} امتیاز',
        style: TextStyle(
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _balanceCard(BuildContext context, LoyaltySummary s) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.primaryContainer],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.onPrimary.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.emoji_events_outlined,
              size: 34,
              color: Colors.black,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'موجودی امتیاز شما',
                  style: TextStyle(
                    color: scheme.onPrimary.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatPrice(s.balance)} امتیاز',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: scheme.onPrimary,
                  ),
                ),
                if (s.lifetimePoints > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    'مجموع امتیازهای کسب‌شده: ${formatPrice(s.lifetimePoints)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onPrimary.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _missionCard(BuildContext context, LoyaltyMission m) {
    final scheme = Theme.of(context).colorScheme;
    final busy = _busyId == m.id;
    final icon = _iconFor(m.icon, fallback: Icons.flag_outlined);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(
                    icon,
                    color: icon == Icons.star_outline
                        ? NegarColors.star
                        : Colors.black,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (m.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          m.description,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _pointsChip(context, m.points),
              ],
            ),
            if (m.target > 1 || m.progress > 0) ...[
              const SizedBox(height: 12),
              Semantics(
                label: 'پیشرفت ماموریت',
                value: '${formatPrice(m.progress)} از ${formatPrice(m.target)}',
                child: LinearProgressIndicator(value: m.fraction),
              ),
              const SizedBox(height: 6),
              Text(
                '${formatPrice(m.progress)} از ${formatPrice(m.target)}',
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (m.isClaimed)
                  Chip(
                    avatar: Icon(
                      Icons.check_circle,
                      size: 18,
                      color: Colors.black,
                    ),
                    label: const Text('دریافت شده'),
                  )
                else if (m.isClaimable)
                  FilledButton.icon(
                    onPressed: busy ? null : () => _claimMission(m),
                    icon: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.card_giftcard_outlined, size: 20),
                    label: const Text('دریافت امتیاز'),
                  )
                else if (m.hasLink)
                  OutlinedButton.icon(
                    onPressed: () => _openLink(m.link),
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: const Text('انجام ماموریت'),
                  )
                else
                  Text(
                    'در حال انجام',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _rewardCard(
    BuildContext context,
    LoyaltyReward r,
    int balance,
    String currency,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final afford = r.canAfford(balance);
    final busy = _busyId == r.id;
    final icon = _iconFor(r.icon, fallback: Icons.local_offer_outlined);
    final label = _discountLabel(
      label: '',
      discountType: r.discountType,
      amount: r.amount,
      freeShipping: r.freeShipping,
      currency: currency,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(
                    icon,
                    color: icon == Icons.star_outline
                        ? NegarColors.star
                        : Colors.black,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (r.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          r.description,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                      if (label.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          label,
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _pointsChip(context, r.pointsCost),
                const Spacer(),
                FilledButton.icon(
                  onPressed: afford && !busy
                      ? () => _redeemReward(r, balance)
                      : null,
                  icon: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.redeem_outlined, size: 20),
                  label: const Text('دریافت جایزه'),
                ),
              ],
            ),
            if (!afford) ...[
              const SizedBox(height: 8),
              Text(
                'برای دریافت این جایزه ${formatPrice(r.missingPoints(balance))} امتیاز دیگر نیاز دارید',
                style: TextStyle(fontSize: 13, color: scheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _codeCard(BuildContext context, LoyaltyCode c, String currency) {
    final scheme = Theme.of(context).colorScheme;
    final (statusText, statusColor) = switch (c.status) {
      LoyaltyCodeStatus.active => ('فعال', Colors.green),
      LoyaltyCodeStatus.used => ('استفاده‌شده', scheme.onSurfaceVariant),
      LoyaltyCodeStatus.expired => ('منقضی‌شده', scheme.error),
    };
    final label = _discountLabel(
      label: c.label,
      discountType: c.discountType,
      amount: c.amount,
      freeShipping: c.freeShipping,
      currency: currency,
    );
    final subtitleParts = <String>[
      if (label.isNotEmpty) label,
      if (c.title.isNotEmpty && c.title != label) c.title,
      if (c.expiresAt.isNotEmpty) 'انقضا: ${formatOrderDate(c.expiresAt)}',
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: SelectableText(
                        c.code,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                  if (subtitleParts.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitleParts.join(' • '),
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
            Chip(
              label: Text(statusText),
              backgroundColor: statusColor.withValues(alpha: 0.12),
              side: BorderSide.none,
            ),
            IconButton(
              tooltip: 'کپی کد تخفیف',
              onPressed: c.isActive ? () => _copyCode(c.code) : null,
              icon: const Icon(Icons.content_copy_outlined),
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyRow(BuildContext context, PointsHistoryEntry h) {
    final scheme = Theme.of(context).colorScheme;
    final color = h.isEarn ? Colors.green : scheme.error;
    final sign = h.isEarn ? '+' : '−';
    return Card(
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            h.isEarn ? Icons.arrow_upward : Icons.arrow_downward,
            size: 18,
            color: Colors.black,
          ),
        ),
        title: Text(h.title.isNotEmpty ? h.title : h.type),
        subtitle: Text(
          [
            if (h.date.isNotEmpty) formatOrderDate(h.date),
            if (h.balanceAfter != null)
              'موجودی: ${formatPrice(h.balanceAfter!)}',
          ].join(' • '),
        ),
        trailing: Text(
          '$sign${formatPrice(h.points.abs())}',
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _emptyText(BuildContext context, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Text(text, style: TextStyle(color: scheme.onSurfaceVariant)),
    );
  }

  Widget _errorState(BuildContext context, Object error) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                Icons.card_membership_outlined,
                size: 56,
                color: Colors.black,
              ),
              const SizedBox(height: 16),
              const Text(
                'باشگاه مشتریان فعلاً در دسترس نیست',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                _errorText(error),
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => ref.read(loyaltyProvider.notifier).refresh(),
                child: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = ref
        .watch(bootProvider)
        .maybeWhen(data: (b) => b.store.currencySymbol, orElse: () => 'تومان');
    final summary = ref.watch(loyaltyProvider);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: RefreshIndicator(
        onRefresh: () => ref.read(loyaltyProvider.notifier).refresh(),
        child: summary.when(
          loading: () => const SkeletonList(),
          error: (e, _) => _errorState(context, e),
          data: (s) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _balanceCard(context, s),
              const SizedBox(height: 24),
              _sectionHeader(context, Icons.flag_outlined, 'کسب امتیاز'),
              const SizedBox(height: 4),
              Text(
                'ماموریت‌ها را کامل کنید و امتیاز بگیرید',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              if (s.missions.isEmpty)
                _emptyText(context, 'در حال حاضر ماموریتی تعریف نشده است')
              else
                for (final m in s.missions) ...[
                  _missionCard(context, m),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 14),
              _sectionHeader(context, Icons.redeem_outlined, 'دریافت جایزه'),
              const SizedBox(height: 4),
              Text(
                'امتیازهایتان را با جوایز زیر مبادله کنید',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              if (s.rewards.isEmpty)
                _emptyText(context, 'هنوز جایزه‌ای برای دریافت تعریف نشده است')
              else
                for (final r in s.rewards) ...[
                  _rewardCard(context, r, s.balance, currency),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 14),
              _sectionHeader(
                context,
                Icons.confirmation_number_outlined,
                'کدهای تخفیف من',
              ),
              const SizedBox(height: 12),
              if (s.codes.isEmpty)
                _emptyText(
                  context,
                  'هنوز کد تخفیفی دریافت نکرده‌اید. '
                  'از بخش «دریافت جایزه» با امتیازهایتان کد بگیرید',
                )
              else
                for (final c in s.codes) ...[
                  _codeCard(context, c, currency),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 14),
              _sectionHeader(context, Icons.history, 'تاریخچه امتیازات'),
              const SizedBox(height: 12),
              if (s.history.isEmpty)
                _emptyText(context, 'هنوز تراکنش امتیازی ثبت نشده است')
              else
                for (final h in s.history) ...[
                  _historyRow(context, h),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ),
    );
  }
}
