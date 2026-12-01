import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/core/l10n/app_localizations.dart';
import 'package:magic_sticker_island/core/progress/profile_progress_controller.dart';
import 'package:magic_sticker_island/core/subscription/subscription_manager.dart';
import 'package:magic_sticker_island/features/house/scene_screen.dart';
import 'package:magic_sticker_island/features/house/scene_store.dart';
import 'package:magic_sticker_island/features/house/sticker_catalog.dart';
import 'package:magic_sticker_island/features/profile/profile_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StringBundle extends CachingAssetBundle {
  _StringBundle(this.payload);

  final String payload;

  @override
  Future<String> loadString(String key, {bool cache = true}) async => payload;

  @override
  Future<ByteData> load(String key) async => ByteData(0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppLocalizations.preload();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<StickerCatalog> loadCatalog() {
    final json = jsonEncode(<String, dynamic>{
      'categories': [
        {
          'id': 'animals',
          'names': {
            'en': 'Animals',
          },
        },
      ],
      'stickers': [
        {
          'id': 'cat',
          'category': 'animals',
          'asset': 'assets/missing/cat.png',
          'emoji': '🐱',
          'price': 0,
          'names': {'en': 'Cat'},
        },
        {
          'id': 'dog',
          'category': 'animals',
          'asset': 'assets/missing/dog.png',
          'emoji': '🐶',
          'price': 10,
          'names': {'en': 'Dog'},
        },
      ],
      'milestones': [],
    });

    return StickerCatalog.load(bundle: _StringBundle(json));
  }

  Future<ProfileProgressController> buildProgress(String id, int coins) async {
    final progress = await ProfileProgressController.load(
      profileId: id,
      subscriptionManager: SubscriptionManager(),
    );
    if (coins > 0) {
      await progress.addCoins(coins);
    }
    return progress;
  }

  Widget app(SceneScreen screen) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: screen,
    );
  }

  SceneScreen screen({
    required String profileId,
    required ProfileProgressController progress,
    required StickerCatalog catalog,
  }) {
    return SceneScreen(
      profile: ChildProfile(
        id: profileId,
        name: 'Kid',
        dob: '2021-01-01',
        mainLanguage: 'en',
      ),
      progress: progress,
      catalog: catalog,
      sceneId: 'house',
      titleKey: 'houseTitle',
      fallbackEmoji: '🏠',
      fallbackColors: const [Color(0xFF9BE7FF), Color(0xFFFFF3B0)],
    );
  }

  testWidgets('scene tray and zoom interactions work', (tester) async {
    final catalog = await loadCatalog();
    const profileId = 'kid-scene-free';
    final progress = await buildProgress(profileId, 0);

    final store = await SceneStore.load(profileId: profileId, sceneId: 'house');
    await store.addSticker('cat');

    await tester.pumpWidget(
      app(screen(profileId: profileId, progress: progress, catalog: catalog)),
    );
    await tester.pumpAndSettle();

    expect(find.text('This room looks a little empty'), findsNothing);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Animals'), findsOneWidget);

    await tester.tap(find.byTooltip('Pinch to resize'));
    await tester.pumpAndSettle();

    expect(find.text('Pinch zoom ON'), findsOneWidget);
  });

  testWidgets('paid sticker purchase flow and shortfall toast', (tester) async {
    final catalog = await loadCatalog();
    const profileId = 'kid-scene-paid';
    final progress = await buildProgress(profileId, 5);

    final store = await SceneStore.load(profileId: profileId, sceneId: 'house');
    await store.addSticker('cat');

    await tester.pumpWidget(
      app(screen(profileId: profileId, progress: progress, catalog: catalog)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dog').first);
    await tester.pumpAndSettle();

    expect(find.text('Buy this sticker?'), findsOneWidget);
    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();

    expect(find.text('Not enough coins. You need 5 more.'), findsOneWidget);
    expect(progress.coins, 5);

    await progress.addCoins(10);

    await tester.tap(find.text('Dog').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();

    expect(progress.coins, 5);
    expect(progress.isStickerOwned('dog'), isTrue);
  });
}
