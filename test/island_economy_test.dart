import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/core/progress/profile_progress_controller.dart';
import 'package:magic_sticker_island/core/subscription/subscription_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SubscriptionManager subscription;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    subscription = SubscriptionManager();
  });

  Future<ProfileProgressController> loadKid(String id) {
    return ProfileProgressController.load(
      profileId: id,
      subscriptionManager: subscription,
    );
  }

  group('島嶼解鎖經濟閉環', () {
    test('解鎖扣幣', () async {
      final progress = await loadKid('kid-unlock');
      await progress.addCoins(200);

      expect(await progress.unlockZone(index: 1, cost: 150), isTrue);
      expect(progress.coins, 50);
      expect(progress.isZoneUnlocked(1), isTrue);
    });

    test('重複解鎖不重複扣款', () async {
      final progress = await loadKid('kid-idempotent');
      await progress.addCoins(200);

      expect(await progress.unlockZone(index: 1, cost: 150), isTrue);
      expect(await progress.unlockZone(index: 1, cost: 150), isTrue);
      expect(progress.coins, 50);
      expect(progress.isZoneUnlocked(1), isTrue);
    });

    test('餘額不足不扣款', () async {
      final progress = await loadKid('kid-poor');
      await progress.addCoins(100);

      expect(await progress.unlockZone(index: 1, cost: 150), isFalse);
      expect(progress.coins, 100);
      expect(progress.isZoneUnlocked(1), isFalse);
    });

    test('商店購買後永久擁有', () async {
      final progress = await loadKid('kid-shop');
      await progress.addCoins(200);

      expect(await progress.purchaseSticker(id: 'dog', cost: 120), isTrue);
      expect(progress.coins, 80);
      expect(progress.isStickerOwned('dog'), isTrue);

      // 重新載入後仍永久擁有。
      final reloaded = await loadKid('kid-shop');
      expect(reloaded.isStickerOwned('dog'), isTrue);
      expect(reloaded.coins, 80);

      // 重複購買不重複扣款。
      expect(await reloaded.purchaseSticker(id: 'dog', cost: 120), isTrue);
      expect(reloaded.coins, 80);
    });

    test('舊存檔缺欄位可載入', () async {
      // 模擬 M4 之前的舊存檔：只有 coins 與 unlockedZones，沒有 ownedStickers。
      final encoded = base64Url.encode(utf8.encode('kid-legacy'));
      final key = 'profile_progress_v1_$encoded';
      SharedPreferences.setMockInitialValues(<String, Object>{
        key: jsonEncode(<String, dynamic>{
          'coins': 42,
          'unlockedZones': <int>[1],
        }),
      });

      final progress = await loadKid('kid-legacy');
      expect(progress.coins, 42);
      expect(progress.isZoneUnlocked(1), isTrue);
      expect(progress.ownedStickers, isEmpty);
      expect(progress.isStickerOwned('dog'), isFalse);
    });
  });
}
