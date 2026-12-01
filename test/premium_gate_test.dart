import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/core/progress/profile_progress_controller.dart';
import 'package:magic_sticker_island/core/subscription/premium_gate.dart';
import 'package:magic_sticker_island/core/subscription/subscription_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// M5 訂閱閘門測試。
///
/// 透過 [SubscriptionManager.debugSetPremium] 注入假的 Premium 狀態，
/// 驗證同一批規則在「免費版」與「訂閱版」兩種情況下的行為。
void main() {
  late SubscriptionManager subscription;
  late PremiumGate gate;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    subscription = SubscriptionManager();
    gate = subscription.gate;
  });

  group('限制 1：建立第二個帳戶', () {
    test('免費版已有 1 個帳戶時被攔', () {
      expect(gate.canAddAdditionalProfile(0), isTrue);
      expect(gate.canAddAdditionalProfile(1), isFalse);
    });

    test('Premium 可建立第二個帳戶', () {
      subscription.debugSetPremium(true);
      expect(gate.canAddAdditionalProfile(1), isTrue);
      expect(gate.canAddAdditionalProfile(2), isTrue);
    });
  });

  group('限制 2：解鎖島嶼區域', () {
    test('免費版解鎖區域被攔', () {
      expect(gate.canUnlockZone(), isFalse);
    });

    test('Premium 可解鎖區域', () {
      subscription.debugSetPremium(true);
      expect(gate.canUnlockZone(), isTrue);
    });
  });

  group('限制 3：每日挑戰第二次', () {
    test('免費版當日已開始過不可再挑戰', () {
      expect(gate.canStartDailyChallengeAgain(false), isTrue);
      expect(gate.canStartDailyChallengeAgain(true), isFalse);
    });

    test('Premium 可再次挑戰', () {
      subscription.debugSetPremium(true);
      expect(gate.canStartDailyChallengeAgain(true), isTrue);
    });
  });

  group('限制 4：每日挑戰雙倍獎勵', () {
    test('免費版無雙倍', () {
      expect(gate.dailyChallengeReward(3), 3);
    });

    test('Premium 有雙倍', () {
      subscription.debugSetPremium(true);
      expect(gate.dailyChallengeReward(3), 6);
    });
  });

  group('限制 5：累積限定貼紙', () {
    test('免費版達標仍鎖定，Premium 才可領取', () {
      expect(gate.canClaimMilestoneSticker(true), isFalse);

      subscription.debugSetPremium(true);
      expect(gate.canClaimMilestoneSticker(true), isTrue);
      expect(gate.canClaimMilestoneSticker(false), isFalse);
    });
  });

  group('ProfileProgressController 整合', () {
    test('Premium 可重複開始當日挑戰，但累積次數不灌水', () async {
      final progress = await ProfileProgressController.load(
        profileId: 'kid-retry',
        subscriptionManager: subscription,
      );

      expect(await progress.startDailyChallenge(), isTrue);
      expect(progress.challengeParticipationCount, 1);

      // 免費版第二次被攔。
      expect(await progress.startDailyChallenge(), isFalse);

      subscription.debugSetPremium(true);
      // 訂閱版可重複挑戰，但累積次數仍維持 1。
      expect(
        await progress.startDailyChallenge(allowRepeat: true),
        isTrue,
      );
      expect(progress.challengeParticipationCount, 1);
    });
  });
}
