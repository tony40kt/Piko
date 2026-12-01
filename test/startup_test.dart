import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/app.dart';
import 'package:magic_sticker_island/core/l10n/app_localizations.dart';
import 'package:magic_sticker_island/core/subscription/subscription_manager.dart';
import 'package:magic_sticker_island/features/island/island_screen.dart';
import 'package:magic_sticker_island/features/profile/profile_controller.dart';
import 'package:magic_sticker_island/features/profile/profile_screens.dart';
import 'package:magic_sticker_island/features/quiz/quiz_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 建立含有指定帳戶數量的控制器。
Future<ProfileController> seeded(int count) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});

  final controller = await ProfileController.load();

  for (var index = 0; index < count; index++) {
    await controller.createProfile(
      name: 'Kid$index',
      dob: '2020-01-01',
      mainLanguage: 'zh-TW',
    );
  }

  return ProfileController.load();
}

Future<PikoApp> appWithProfiles(int count) async {
  final profileController = await seeded(count);
  return PikoApp(
    controller: profileController,
    quizController: QuizController.forTest(items: const []),
    subscription: SubscriptionManager(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppLocalizations.preload();
  });

  testWidgets('0 profiles shows create screen', (tester) async {
    await tester.pumpWidget(await appWithProfiles(0));
    await tester.pumpAndSettle();

    expect(find.byType(CreateProfileScreen), findsOneWidget);
  });

  testWidgets('1 profile goes to island', (tester) async {
    await tester.pumpWidget(await appWithProfiles(1));
    await tester.pumpAndSettle();

    expect(find.byType(IslandScreen), findsOneWidget);
  });

  testWidgets('2 profiles shows selection', (tester) async {
    await tester.pumpWidget(await appWithProfiles(2));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileSelectionScreen), findsOneWidget);
  });

  testWidgets('locale switches text', (tester) async {
    tester.platformDispatcher.localesTestValue = const [
      Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hans',
        countryCode: 'CN',
      ),
    ];

    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(await appWithProfiles(0));
    await tester.pumpAndSettle();

    expect(find.text('创建个人档案'), findsOneWidget);
  });

  test('edit profile persists', () async {
    final controller = await seeded(1);
    final original = controller.profiles.first;

    await controller.editProfile(
      original.copyWith(name: 'New'),
    );

    final reloadedController = await ProfileController.load();

    expect(reloadedController.profiles.first.name, 'New');
  });

  test('delete profile persists', () async {
    final controller = await seeded(1);
    final id = controller.profiles.first.id;

    await controller.deleteProfile(id);
    final reloaded = await ProfileController.load();

    expect(reloaded.profileCount, 0);
  });
}
