import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/core/progress/profile_progress_controller.dart';
import 'package:magic_sticker_island/core/subscription/subscription_manager.dart';
import 'package:magic_sticker_island/features/quiz/quiz_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('regular award formula', () {
    final controller = QuizController.forTest(items: const []);

    test('perfect answer at age 2 gives 15', () {
      expect(
        controller.calculateRegularAward(targetAge: 2, wrongCount: 0),
        15,
      );
    });

    test('one wrong answer gives 13', () {
      expect(
        controller.calculateRegularAward(targetAge: 2, wrongCount: 1),
        13,
      );
    });

    test('penalty stops at floor of 5', () {
      expect(
        controller.calculateRegularAward(targetAge: 2, wrongCount: 10),
        5,
      );
    });

    test('age bonus is applied before ceiling', () {
      // 15 * 1.1 = 16.5 -> 17
      expect(
        controller.calculateRegularAward(targetAge: 3, wrongCount: 0),
        17,
      );
      // 15 * 1.2 = 18
      expect(
        controller.calculateRegularAward(targetAge: 4, wrongCount: 0),
        18,
      );
    });
  });

  group('age from date of birth', () {
    final now = DateTime(2026, 11, 30);

    test('counts month and day, not just year', () {
      expect(QuizController.ageFromDob('2023-12-01', now: now), 2);
      expect(QuizController.ageFromDob('2023-11-01', now: now), 3);
    });

    test('clamps to 2..6', () {
      expect(QuizController.ageFromDob('2025-01-01', now: now), 2);
      expect(QuizController.ageFromDob('2010-01-01', now: now), 6);
    });
  });

  group('profile progress', () {
    late SubscriptionManager subscription;

    setUp(() {
      subscription = SubscriptionManager();
    });

    test('coins accumulate and persist', () async {
      final progress = await ProfileProgressController.load(
        profileId: 'kid-1',
        subscriptionManager: subscription,
      );
      await progress.addCoins(15);
      await progress.addCoins(3);

      expect(progress.coins, 18);

      final reloaded = await ProfileProgressController.load(
        profileId: 'kid-1',
        subscriptionManager: subscription,
      );
      expect(reloaded.coins, 18);
    });

    test('free tier is limited to one portal per day', () async {
      final progress = await ProfileProgressController.load(
        profileId: 'kid-2',
        subscriptionManager: subscription,
      );
      expect(progress.canStartPortal, isTrue);

      await progress.recordPortalStart();
      expect(progress.canStartPortal, isFalse);

      subscription.debugSetPremium(true);
      expect(progress.canStartPortal, isTrue);
    });

    test('daily challenge locks once per day per profile', () async {
      final progress = await ProfileProgressController.load(
        profileId: 'kid-3',
        subscriptionManager: subscription,
      );

      expect(await progress.startDailyChallenge(), isTrue);
      expect(await progress.startDailyChallenge(), isFalse);
      expect(progress.challengeParticipationCount, 1);
      expect(progress.hasStartedChallengeToday, isTrue);
    });

    test('challenge lock is per profile, not global', () async {
      final first = await ProfileProgressController.load(
        profileId: 'kid-a',
        subscriptionManager: subscription,
      );
      final second = await ProfileProgressController.load(
        profileId: 'kid-b',
        subscriptionManager: subscription,
      );

      await first.startDailyChallenge();
      expect(first.hasStartedChallengeToday, isTrue);
      expect(second.hasStartedChallengeToday, isFalse);
    });

    test('unlock zone spends coins and persists', () async {
      final progress = await ProfileProgressController.load(
        profileId: 'kid-4',
        subscriptionManager: subscription,
      );
      await progress.addCoins(200);

      expect(await progress.unlockZone(index: 1, cost: 150), isTrue);
      expect(progress.coins, 50);
      expect(progress.isZoneUnlocked(1), isTrue);

      expect(await progress.unlockZone(index: 2, cost: 300), isFalse);
      expect(progress.isZoneUnlocked(2), isFalse);
    });

    test('milestone stickers require premium to claim', () async {
      var day = DateTime(2026, 11, 1);
      final progress = await ProfileProgressController.load(
        profileId: 'kid-5',
        subscriptionManager: subscription,
        clock: () => day,
      );
      for (var i = 0; i < 5; i++) {
        await progress.startDailyChallenge();
        day = day.add(const Duration(days: 1));
      }

      expect(progress.hasReachedParticipationMilestone(5), isTrue);
      expect(progress.canClaimParticipationSticker(5), isFalse);

      subscription.debugSetPremium(true);
      expect(progress.canClaimParticipationSticker(5), isTrue);
    });
  });
}
