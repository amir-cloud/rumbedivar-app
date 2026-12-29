/// Customer-club (loyalty) DTOs per plugin rumbedivar/v1 GET /loyalty,
/// POST /loyalty/missions/{id}/claim, POST /loyalty/rewards/{id}/redeem.
/// All calls are JWT-scoped server-side; claim/redeem return the full
/// updated summary so the page can re-render from a single payload.
library;

int _int(dynamic v, [int fallback = 0]) {
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? fallback;
}

double _double(dynamic v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? fallback;
}

bool _flag(dynamic v, bool fallback) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.toLowerCase();
    if (s == '1' || s == 'true' || s == 'yes') return true;
    if (s == '0' || s == 'false' || s == 'no') return false;
  }
  return fallback;
}

enum MissionStatus { inProgress, claimable, claimed }

class LoyaltyMission {
  final String id;
  final String title;
  final String description;
  final int points;
  final int progress;
  final int target;
  final MissionStatus status;
  final String link;
  final String icon;

  const LoyaltyMission({
    required this.id,
    this.title = '',
    this.description = '',
    this.points = 0,
    this.progress = 0,
    this.target = 1,
    this.status = MissionStatus.inProgress,
    this.link = '',
    this.icon = '',
  });

  bool get isClaimed => status == MissionStatus.claimed;
  bool get isClaimable => status == MissionStatus.claimable;
  bool get hasLink => link.trim().isNotEmpty;

  /// 0..1 completion fraction for the progress bar.
  double get fraction {
    if (target <= 0) return 0;
    return (progress / target).clamp(0.0, 1.0);
  }

  LoyaltyMission copyWith({MissionStatus? status, int? progress}) {
    return LoyaltyMission(
      id: id,
      title: title,
      description: description,
      points: points,
      progress: progress ?? this.progress,
      target: target,
      status: status ?? this.status,
      link: link,
      icon: icon,
    );
  }

  factory LoyaltyMission.fromJson(Map<String, dynamic> j) {
    final target = _int(j['target'] ?? j['goal'], 1);
    final progress = _int(j['progress'] ?? j['current'], 0);
    final rawStatus = (j['status'] ?? '').toString().toLowerCase();
    final claimed =
        _flag(j['claimed'] ?? j['is_claimed'], false) ||
        rawStatus == 'claimed' ||
        rawStatus == 'done' ||
        rawStatus == 'completed';
    final status = claimed
        ? MissionStatus.claimed
        : (rawStatus == 'claimable' ||
              rawStatus == 'available' ||
              rawStatus == 'ready' ||
              progress >= target)
        ? MissionStatus.claimable
        : MissionStatus.inProgress;
    return LoyaltyMission(
      id: (j['id'] ?? j['key'] ?? '').toString(),
      title: (j['title'] ?? j['name'] ?? '').toString(),
      description: (j['description'] ?? j['desc'] ?? '').toString(),
      points: _int(j['points'] ?? j['points_reward'] ?? j['reward_points']),
      progress: progress,
      target: target <= 0 ? 1 : target,
      status: status,
      link: (j['link'] ?? j['url'] ?? j['action_url'] ?? j['target'] ?? '')
          .toString(),
      icon: (j['icon'] ?? '').toString(),
    );
  }
}

class LoyaltyReward {
  final String id;
  final String title;
  final String description;
  final int pointsCost;
  final String discountType;
  final double amount;
  final bool freeShipping;
  final int expiresDays;
  final String icon;

  const LoyaltyReward({
    required this.id,
    this.title = '',
    this.description = '',
    this.pointsCost = 0,
    this.discountType = 'percent',
    this.amount = 0,
    this.freeShipping = false,
    this.expiresDays = 30,
    this.icon = '',
  });

  bool get isFreeShipping => freeShipping || discountType == 'free_shipping';

  bool canAfford(int balance) => pointsCost <= balance;

  int missingPoints(int balance) =>
      pointsCost > balance ? pointsCost - balance : 0;

  factory LoyaltyReward.fromJson(Map<String, dynamic> j) {
    final type = (j['discount_type'] ?? j['type'] ?? 'percent')
        .toString()
        .toLowerCase();
    return LoyaltyReward(
      id: (j['id'] ?? j['key'] ?? '').toString(),
      title: (j['title'] ?? j['name'] ?? '').toString(),
      description: (j['description'] ?? j['desc'] ?? '').toString(),
      pointsCost: _int(j['points_cost'] ?? j['cost'] ?? j['points']),
      discountType: type,
      amount: _double(j['amount'] ?? j['discount'] ?? j['value']),
      freeShipping: _flag(j['free_shipping'], type == 'free_shipping'),
      expiresDays: _int(j['expires_days'] ?? j['expiry_days'], 30),
      icon: (j['icon'] ?? '').toString(),
    );
  }
}

enum LoyaltyCodeStatus { active, used, expired }

class LoyaltyCode {
  final int id;
  final String code;
  final String title;
  final String rewardId;
  final LoyaltyCodeStatus status;
  final String claimedAt;
  final String expiresAt;
  final double amount;
  final String discountType;
  final bool freeShipping;
  final String label;

  const LoyaltyCode({
    required this.id,
    required this.code,
    this.title = '',
    this.rewardId = '',
    this.status = LoyaltyCodeStatus.active,
    this.claimedAt = '',
    this.expiresAt = '',
    this.amount = 0,
    this.discountType = '',
    this.freeShipping = false,
    this.label = '',
  });

  bool get isActive => status == LoyaltyCodeStatus.active;

  factory LoyaltyCode.fromJson(Map<String, dynamic> j) {
    final rawStatus = (j['status'] ?? '').toString().toLowerCase();
    final status = switch (rawStatus) {
      'used' || 'redeemed' || 'consumed' => LoyaltyCodeStatus.used,
      'expired' || 'invalid' => LoyaltyCodeStatus.expired,
      _ => LoyaltyCodeStatus.active,
    };
    final expires = (j['expires_at'] ?? j['date_expires'] ?? j['expires'] ?? '')
        .toString();
    // ISO expiry in the past counts as expired even if the stored
    // status was never updated server-side (Jalali strings don't parse
    // and keep the server-provided status).
    final parsed = DateTime.tryParse(expires);
    final effective = status != LoyaltyCodeStatus.active || parsed == null
        ? status
        : (parsed.isBefore(DateTime.now())
              ? LoyaltyCodeStatus.expired
              : status);
    final type = (j['discount_type'] ?? j['type'] ?? '').toString();
    return LoyaltyCode(
      id: _int(j['id']),
      code: (j['code'] ?? '').toString(),
      title: (j['title'] ?? j['reward_title'] ?? '').toString(),
      rewardId: (j['reward_id'] ?? '').toString(),
      status: effective,
      claimedAt: (j['claimed_at'] ?? j['date_created'] ?? j['date'] ?? '')
          .toString(),
      expiresAt: expires,
      amount: _double(j['amount'] ?? j['discount'] ?? j['value']),
      discountType: type,
      freeShipping: _flag(j['free_shipping'], type == 'free_shipping'),
      label: (j['label'] ?? j['description'] ?? '').toString(),
    );
  }
}

class PointsHistoryEntry {
  final int id;
  final String type;
  final String title;
  final int points;
  final int? balanceAfter;
  final String date;
  final String reference;

  const PointsHistoryEntry({
    required this.id,
    this.type = '',
    this.title = '',
    this.points = 0,
    this.balanceAfter,
    this.date = '',
    this.reference = '',
  });

  bool get isEarn => points >= 0;

  factory PointsHistoryEntry.fromJson(Map<String, dynamic> j) {
    return PointsHistoryEntry(
      id: _int(j['id']),
      type: (j['type'] ?? j['kind'] ?? '').toString(),
      title: (j['title'] ?? j['description'] ?? j['label'] ?? '').toString(),
      points: _int(j['points'] ?? j['amount'] ?? j['delta']),
      balanceAfter: j['balance_after'] == null
          ? null
          : _int(j['balance_after'] ?? j['balance']),
      date: (j['date_created'] ?? j['date'] ?? j['created_at'] ?? '')
          .toString(),
      reference: (j['reference'] ?? j['ref'] ?? '').toString(),
    );
  }
}

class LoyaltySummary {
  final int balance;
  final int lifetimePoints;
  final List<LoyaltyMission> missions;
  final List<LoyaltyReward> rewards;
  final List<LoyaltyCode> codes;
  final List<PointsHistoryEntry> history;

  const LoyaltySummary({
    this.balance = 0,
    this.lifetimePoints = 0,
    this.missions = const [],
    this.rewards = const [],
    this.codes = const [],
    this.history = const [],
  });

  static List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) parse) {
    if (v is List) {
      return v.whereType<Map<String, dynamic>>().map(parse).toList();
    }
    return const [];
  }

  factory LoyaltySummary.fromJson(Map<String, dynamic> j) {
    final data = j['data'] is Map<String, dynamic>
        ? j['data'] as Map<String, dynamic>
        : j;
    final root = data['loyalty'] is Map<String, dynamic>
        ? data['loyalty'] as Map<String, dynamic>
        : data;
    return LoyaltySummary(
      balance: _int(root['balance'] ?? root['points'] ?? root['total_points']),
      lifetimePoints: _int(
        root['lifetime_points'] ?? root['total_earned'] ?? root['lifetime'],
      ),
      missions: _list(
        root['missions'],
        LoyaltyMission.fromJson,
      ).where((m) => m.id.isNotEmpty).toList(),
      rewards: _list(
        root['rewards'] ?? root['prizes'],
        LoyaltyReward.fromJson,
      ).where((r) => r.id.isNotEmpty).toList(),
      codes: _list(
        root['codes'] ?? root['my_codes'] ?? root['coupons'],
        LoyaltyCode.fromJson,
      ).where((c) => c.code.isNotEmpty).toList(),
      history: _list(
        root['history'] ?? root['points_history'] ?? root['transactions'],
        PointsHistoryEntry.fromJson,
      ).toList(),
    );
  }
}
