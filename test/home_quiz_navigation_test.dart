import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/app.dart';
import 'package:magic_sticker_island/core/l10n/app_localizations.dart';
import 'package:magic_sticker_island/core/subscription/subscription_manager.dart';
import 'package:magic_sticker_island/features/profile/profile_controller.dart';
import 'package:magic_sticker_island/features/quiz/quiz_controller.dart';
import 'package:magic_sticker_island/features/quiz/quiz_screens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppLocalizations.preload();
  });

  testWidgets('island buttons open portal and daily challenge', (tester) async {
    // 測試以繁體中文介面進行，確保標籤與 l10n 資源一致。
    tester.platformDispatcher.localesTestValue = const [
      Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hant',
        countryCode: 'TW',
      ),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final profileController = await ProfileController.load();
    await profileController.createProfile(
      name: 'Test',
      dob: '2020-01-01',
      mainLanguage: 'zh-TW',
    );

    final quizController = QuizController.forTest(
      items: const [
        QuizItem(
          id: 'test_question',
          category: 'language',
          type: 1,
          targetAge: 2,
          imageUrl: null,
          translations: {
            'zh-TW': QuizTranslation(
              questionText: '測試題目',
              correctAnswer: '正確答案',
              options: ['正確答案', '其他答案'],
            ),
          },
        ),
      ],
    );

    await tester.pumpWidget(
      PikoApp(
        controller: profileController,
        quizController: quizController,
        subscription: SubscriptionManager(),
      ),
    );
    await tester.pumpAndSettle();

    // 冒險傳送門 -> 選項頁 -> 答題頁
    await tester.tap(find.text('冒險傳送門'));
    await tester.pumpAndSettle();
    expect(find.byType(PortalScreen), findsOneWidget);

    await tester.tap(find.text('開始冒險'));
    await tester.pumpAndSettle();
    expect(find.byType(QuizPlayScreen), findsOneWidget);
    expect(find.text('測試題目'), findsOneWidget);

    await tester.tap(find.text('正確答案'));
    await tester.pumpAndSettle();
    expect(find.text('冒險完成'), findsOneWidget);

    await tester.tap(find.text('確定'));
    await tester.pumpAndSettle();

    // 回到島嶼，再開每日挑戰
    await tester.tap(find.text('每日挑戰碼頭'));
    await tester.pumpAndSettle();
    expect(find.byType(DailyChallengeScreen), findsOneWidget);
    expect(find.text('開始冒險'), findsOneWidget);
  });
}
