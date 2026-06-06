// Subscription model — defines plans and user subscription state

enum SubscriptionPlan { free, premium, familyPlus }
enum SubscriptionStatus { active, expired, cancelled, trial }
enum BillingCycle { monthly, yearly }

extension SubscriptionPlanX on SubscriptionPlan {
  String get displayName => switch (this) {
        SubscriptionPlan.free       => 'Free',
        SubscriptionPlan.premium    => 'Premium',
        SubscriptionPlan.familyPlus => 'Family Plus',
      };

  String get emoji => switch (this) {
        SubscriptionPlan.free       => '🆓',
        SubscriptionPlan.premium    => '⭐',
        SubscriptionPlan.familyPlus => '👨‍👩‍👧',
      };

  int get monthlyPriceInr => switch (this) {
        SubscriptionPlan.free       => 0,
        SubscriptionPlan.premium    => 199,
        SubscriptionPlan.familyPlus => 349,
      };

  int get yearlyPriceInr => switch (this) {
        SubscriptionPlan.free       => 0,
        SubscriptionPlan.premium    => 1799,
        SubscriptionPlan.familyPlus => 2999,
      };

  int get maxDocuments => switch (this) {
        SubscriptionPlan.free       => 25,
        SubscriptionPlan.premium    => 999999,
        SubscriptionPlan.familyPlus => 999999,
      };

  int get maxAiQueriesPerDay => switch (this) {
        SubscriptionPlan.free       => 3,
        SubscriptionPlan.premium    => 50,
        SubscriptionPlan.familyPlus => 100,
      };

  bool get hasAiAssistant         => this != SubscriptionPlan.free;
  bool get hasActionCenter        => this != SubscriptionPlan.free;
  bool get hasOpportunityEngine   => this != SubscriptionPlan.free;
  bool get hasFamilySharing       => this == SubscriptionPlan.familyPlus;
  bool get hasExportReports       => this == SubscriptionPlan.familyPlus;
  bool get hasEmergencyVault      => this != SubscriptionPlan.free;
  bool get hasPriorityProcessing  => this == SubscriptionPlan.familyPlus;

  List<String> get features => switch (this) {
        SubscriptionPlan.free => [
            '25 documents',
            '1 family vault',
            'Basic reminders',
            'Document search',
          ],
        SubscriptionPlan.premium => [
            'Unlimited documents',
            'AI assistant (50 queries/day)',
            'Smart action center',
            'Opportunity detection',
            'Emergency vault access',
            'Advanced reminders',
          ],
        SubscriptionPlan.familyPlus => [
            'Everything in Premium',
            'Family sharing (up to 6 members)',
            'Priority AI processing',
            'Export PDF/CSV reports',
            'WhatsApp reminders (coming soon)',
            '100 AI queries/day',
          ],
      };
}

class SubscriptionModel {
  final String id;
  final String userId;
  final SubscriptionPlan plan;
  final SubscriptionStatus status;
  final BillingCycle? billingCycle;
  final DateTime? startDate;
  final DateTime? expiryDate;
  final String? razorpayOrderId;    // TODO: Set when Razorpay is integrated
  final String? razorpayPaymentId;  // TODO: Set after payment success
  final bool isTrialActive;
  final DateTime createdAt;

  const SubscriptionModel({
    required this.id,
    required this.userId,
    required this.plan,
    required this.status,
    this.billingCycle,
    this.startDate,
    this.expiryDate,
    this.razorpayOrderId,
    this.razorpayPaymentId,
    this.isTrialActive = false,
    required this.createdAt,
  });

  bool get isActive =>
      status == SubscriptionStatus.active || isTrialActive;

  bool get isPaid => plan != SubscriptionPlan.free;

  int get daysUntilExpiry =>
      expiryDate?.difference(DateTime.now()).inDays ?? 0;

  factory SubscriptionModel.free(String userId) => SubscriptionModel(
        id: 'free_$userId',
        userId: userId,
        plan: SubscriptionPlan.free,
        status: SubscriptionStatus.active,
        createdAt: DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'plan': plan.name,
        'status': status.name,
        'billingCycle': billingCycle?.name,
        'startDate': startDate?.toIso8601String(),
        'expiryDate': expiryDate?.toIso8601String(),
        'isTrialActive': isTrialActive,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SubscriptionModel.fromJson(Map<String, dynamic> j) =>
      SubscriptionModel(
        id: j['id'] as String,
        userId: j['userId'] as String,
        plan: SubscriptionPlan.values
            .firstWhere((e) => e.name == j['plan'],
                orElse: () => SubscriptionPlan.free),
        status: SubscriptionStatus.values
            .firstWhere((e) => e.name == j['status'],
                orElse: () => SubscriptionStatus.active),
        billingCycle: j['billingCycle'] != null
            ? BillingCycle.values
                .firstWhere((e) => e.name == j['billingCycle'])
            : null,
        startDate: j['startDate'] != null
            ? DateTime.parse(j['startDate'] as String)
            : null,
        expiryDate: j['expiryDate'] != null
            ? DateTime.parse(j['expiryDate'] as String)
            : null,
        isTrialActive: j['isTrialActive'] as bool? ?? false,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

// ── Usage Limits ──────────────────────────────────────────────────────────────

class UsageModel {
  final String userId;
  final int documentsUploaded;
  final int aiQueriesUsedToday;
  final int remindersCount;
  final int storageBytesUsed;
  final DateTime lastResetDate;

  const UsageModel({
    required this.userId,
    this.documentsUploaded = 0,
    this.aiQueriesUsedToday = 0,
    this.remindersCount = 0,
    this.storageBytesUsed = 0,
    required this.lastResetDate,
  });

  UsageModel increment({
    int docs = 0,
    int aiQueries = 0,
    int reminders = 0,
    int storageBytes = 0,
  }) =>
      UsageModel(
        userId: userId,
        documentsUploaded: documentsUploaded + docs,
        aiQueriesUsedToday: aiQueriesUsedToday + aiQueries,
        remindersCount: remindersCount + reminders,
        storageBytesUsed: storageBytesUsed + storageBytes,
        lastResetDate: lastResetDate,
      );

  factory UsageModel.empty(String userId) => UsageModel(
        userId: userId,
        lastResetDate: DateTime.now(),
      );
}
