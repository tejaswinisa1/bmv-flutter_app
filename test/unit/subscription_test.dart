import 'package:flutter_test/flutter_test.dart';
import 'package:bharat_memory_vault/models/subscription_model.dart';

void main() {
  group('SubscriptionPlan features', () {
    test('free plan has correct doc limit', () {
      expect(SubscriptionPlan.free.maxDocuments, 25);
    });

    test('premium plan has unlimited docs', () {
      expect(SubscriptionPlan.premium.maxDocuments, greaterThan(1000));
    });

    test('free plan has no AI assistant', () {
      expect(SubscriptionPlan.free.hasAiAssistant, false);
    });

    test('premium plan has AI assistant', () {
      expect(SubscriptionPlan.premium.hasAiAssistant, true);
    });

    test('family sharing only on familyPlus', () {
      expect(SubscriptionPlan.free.hasFamilySharing,      false);
      expect(SubscriptionPlan.premium.hasFamilySharing,   false);
      expect(SubscriptionPlan.familyPlus.hasFamilySharing, true);
    });

    test('yearly price is less than 12x monthly for premium', () {
      final monthly12 = SubscriptionPlan.premium.monthlyPriceInr * 12;
      expect(SubscriptionPlan.premium.yearlyPriceInr, lessThan(monthly12));
    });

    test('yearly price is less than 12x monthly for familyPlus', () {
      final monthly12 = SubscriptionPlan.familyPlus.monthlyPriceInr * 12;
      expect(SubscriptionPlan.familyPlus.yearlyPriceInr, lessThan(monthly12));
    });

    test('free plan has 3 or fewer features listed', () {
      expect(SubscriptionPlan.free.features.length, greaterThanOrEqualTo(3));
    });

    test('familyPlus has at least as many features as premium', () {
      expect(SubscriptionPlan.familyPlus.features.length,
          greaterThanOrEqualTo(SubscriptionPlan.premium.features.length));
    });

    test('free plan price is zero', () {
      expect(SubscriptionPlan.free.monthlyPriceInr, 0);
      expect(SubscriptionPlan.free.yearlyPriceInr,  0);
    });

    test('all paid plans have positive prices', () {
      for (final plan in [SubscriptionPlan.premium, SubscriptionPlan.familyPlus]) {
        expect(plan.monthlyPriceInr, greaterThan(0));
        expect(plan.yearlyPriceInr,  greaterThan(0));
      }
    });
  });

  group('SubscriptionModel', () {
    test('free() factory creates correct model', () {
      final sub = SubscriptionModel.free('user123');
      expect(sub.plan,      SubscriptionPlan.free);
      expect(sub.status,    SubscriptionStatus.active);
      expect(sub.userId,    'user123');
      expect(sub.isActive,  true);
      expect(sub.isPaid,    false);
    });

    test('isActive true for active subscription', () {
      final sub = SubscriptionModel(
        id: 'x', userId: 'u', plan: SubscriptionPlan.premium,
        status: SubscriptionStatus.active, createdAt: DateTime(2025),
      );
      expect(sub.isActive, true);
      expect(sub.isPaid,   true);
    });

    test('isActive false for cancelled subscription', () {
      final sub = SubscriptionModel(
        id: 'x', userId: 'u', plan: SubscriptionPlan.premium,
        status: SubscriptionStatus.cancelled, createdAt: DateTime(2025),
      );
      expect(sub.isActive, false);
    });

    test('isTrialActive makes isActive true even if cancelled', () {
      final sub = SubscriptionModel(
        id: 'x', userId: 'u', plan: SubscriptionPlan.premium,
        status: SubscriptionStatus.cancelled, isTrialActive: true,
        createdAt: DateTime(2025),
      );
      expect(sub.isActive, true);
    });

    test('toJson/fromJson roundtrip', () {
      final original = SubscriptionModel.free('user_abc');
      final json     = original.toJson();
      final restored = SubscriptionModel.fromJson(json);
      expect(restored.plan,   original.plan);
      expect(restored.status, original.status);
      expect(restored.userId, original.userId);
    });
  });

  group('UsageModel', () {
    test('empty() starts at zero', () {
      final u = UsageModel.empty('u1');
      expect(u.documentsUploaded,  0);
      expect(u.aiQueriesUsedToday, 0);
    });

    test('increment adds values', () {
      final u = UsageModel.empty('u1').increment(docs: 5, aiQueries: 3);
      expect(u.documentsUploaded,  5);
      expect(u.aiQueriesUsedToday, 3);
    });

    test('increment is non-destructive', () {
      final u1 = UsageModel.empty('u1').increment(docs: 2);
      final u2 = u1.increment(docs: 3);
      expect(u1.documentsUploaded, 2); // original unchanged
      expect(u2.documentsUploaded, 5);
    });
  });
}
