import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/core/subscription/subscription_manager.dart';
import 'package:magic_sticker_island/features/quiz/quiz_controller.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 離線啟動降級測試（M7 邊界情況第二步）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RevenueCat 離線判定', () {
    test('networkError 判定為離線', () {
      expect(
        SubscriptionManager.isOfflineError(
          PlatformException(code: '${PurchasesErrorCode.networkError.index}'),
        ),
        isTrue,
      );
    });

    test('offlineConnectionError 判定為離線', () {
      expect(
        SubscriptionManager.isOfflineError(
          PlatformException(
            code: '${PurchasesErrorCode.offlineConnectionError.index}',
          ),
        ),
        isTrue,
      );
    });

    test('非網路錯誤不判定為離線', () {
      expect(
        SubscriptionManager.isOfflineError(
          PlatformException(
            code: '${PurchasesErrorCode.purchaseCancelledError.index}',
          ),
        ),
        isFalse,
      );
      expect(SubscriptionManager.isOfflineError(StateError('x')), isFalse);
    });
  });

  group('RevenueCat 訂閱狀態快取', () {
    test('上次已知 Premium 狀態可快取並還原', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      final writer = SubscriptionManager();
      writer.debugSetPremium(true);
      await writer.persistPremiumCache();

      final reader = SubscriptionManager();
      expect(reader.isPremium, isFalse);
      await reader.restoreCachedPremium();
      expect(reader.isPremium, isTrue);
    });

    test('離線啟動時 PremiumGate 仍套用快取權限', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      final writer = SubscriptionManager();
      writer.debugSetPremium(true);
      await writer.persistPremiumCache();

      final reader = SubscriptionManager();
      await reader.restoreCachedPremium();

      expect(reader.gate.canUnlockZone(), isTrue);
      expect(reader.gate.canStartDailyChallengeAgain(true), isTrue);
    });

    test('無快取時維持免費', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      final manager = SubscriptionManager();
      await manager.restoreCachedPremium();
      expect(manager.isPremium, isFalse);
    });
  });

  group('題庫離線降級', () {
    test('題庫資產可從 RootBundle 載入', () async {
      final controller = await QuizController.load();
      expect(controller.allQuestions, isNotEmpty);
    });

    test('題庫資產缺失時回傳空題庫，不阻擋啟動', () async {
      final controller = await QuizController.load(bundle: _MissingBundle());
      expect(controller.allQuestions, isEmpty);
    });
  });
}

class _MissingBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    throw FlutterError('asset not found: $key');
  }
}
