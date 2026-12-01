import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/l10n/app_localizations.dart';
import 'core/subscription/subscription_manager.dart';
import 'features/profile/profile_controller.dart';
import 'features/quiz/quiz_controller.dart';

/// 應用程式進入點。
///
/// 1. 鎖定橫向（README 規格：Landscape Only）
/// 2. 載入本機個人檔案
/// 3. 載入題庫
/// 4. 設定 RevenueCat（金鑰由 --dart-define 傳入，唔會寫入原始碼）
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  await AppLocalizations.preload();

  final controller = await ProfileController.load();
  final quizController = await QuizController.load();

  final subscription = SubscriptionManager();
  const revenueCatKey = String.fromEnvironment('REVENUECAT_API_KEY');
  if (revenueCatKey.isNotEmpty) {
    try {
      await subscription.initialize(apiKey: revenueCatKey);
    } catch (error) {
      // 訂閱服務失敗唔應該阻止小朋友開 App。
      debugPrint('RevenueCat 初始化失敗：$error');
    }
  }

  runApp(
    PikoApp(
      controller: controller,
      quizController: quizController,
      subscription: subscription,
    ),
  );
}
