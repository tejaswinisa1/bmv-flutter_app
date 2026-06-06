// Referral system model

class ReferralModel {
  final String userId;
  final String referralCode;
  final String? referredBy;
  final int referralCount;
  final int rewardCredits; // placeholder for future rewards
  final DateTime createdAt;

  const ReferralModel({
    required this.userId,
    required this.referralCode,
    this.referredBy,
    this.referralCount = 0,
    this.rewardCredits = 0,
    required this.createdAt,
  });

  /// Generate a simple referral code from user ID
  static String generateCode(String userId) {
    final base = userId.replaceAll('-', '').toUpperCase();
    return 'BMV${base.substring(0, 6)}';
  }

  Map<String, dynamic> toJson() => {
        'userId':        userId,
        'referralCode':  referralCode,
        'referredBy':    referredBy,
        'referralCount': referralCount,
        'rewardCredits': rewardCredits,
        'createdAt':     createdAt.toIso8601String(),
      };
}
