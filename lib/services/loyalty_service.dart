import '../core/api_client.dart';
import '../core/app_error.dart';
import '../models/loyalty.dart';

/// Customer-club backend: GET /loyalty,
/// POST /loyalty/missions/{id}/claim, POST /loyalty/rewards/{id}/redeem.
/// All calls JWT-scoped server-side; claim/redeem return the full
/// updated summary.
class LoyaltyService {
  LoyaltyService(this._api);
  final ApiClient _api;

  Future<LoyaltySummary> getLoyalty() async {
    try {
      final j = await _api.get('/loyalty');
      return LoyaltySummary.fromJson(j);
    } on AppError {
      rethrow;
    }
  }

  Future<LoyaltySummary> claimMission(String missionId) async {
    try {
      final j = await _api.post(
        '/loyalty/missions/${Uri.encodeComponent(missionId)}/claim',
        {},
      );
      return LoyaltySummary.fromJson(j);
    } on AppError {
      rethrow;
    }
  }

  Future<LoyaltySummary> redeemReward(String rewardId) async {
    try {
      final j = await _api.post(
        '/loyalty/rewards/${Uri.encodeComponent(rewardId)}/redeem',
        {},
      );
      return LoyaltySummary.fromJson(j);
    } on AppError {
      rethrow;
    }
  }
}
