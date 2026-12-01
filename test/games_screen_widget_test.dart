import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/core/l10n/app_localizations.dart';
import 'package:magic_sticker_island/core/progress/profile_progress_controller.dart';
import 'package:magic_sticker_island/core/subscription/subscription_manager.dart';
import 'package:magic_sticker_island/features/games/games_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppLocalizations.preload();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<ProfileProgressController> progressFor(String id) {
    return ProfileProgressController.load(
      profileId: id,
      subscriptionManager: SubscriptionManager(),
    );
  }

  Widget app(Widget child) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );
  }

  testWidgets('menu can open spot-difference and maze screens', (tester) async {
    final progress = await progressFor('kid-games-menu');

    await tester.pumpWidget(app(GamesScreen(age: 5, progress: progress)));
    await tester.pumpAndSettle();

    expect(find.text('Spot the difference'), findsOneWidget);
    expect(find.text('Little maze'), findsOneWidget);

    await tester.tap(find.text('Spot the difference'));
    await tester.pumpAndSettle();
    expect(find.text('Find all 5 differences'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Little maze'));
    await tester.pumpAndSettle();
    expect(find.text('Use the arrows to walk'), findsOneWidget);
  });

  testWidgets('spot-difference wrong hint and clear flow', (tester) async {
    final progress = await progressFor('kid-games-find-diff');

    await tester.pumpWidget(app(GamesScreen(age: 5, progress: progress)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spot the difference'));
    await tester.pumpAndSettle();

    final compareBoard = find.bySemanticsLabel('Find the differences picture');
    expect(compareBoard, findsOneWidget);

    final rect = tester.getRect(compareBoard);

    Future<void> tapNorm(double x, double y) async {
      await tester.tapAt(
        Offset(rect.left + rect.width * x, rect.top + rect.height * y),
      );
      await tester.pumpAndSettle();
    }

    await tapNorm(0.5, 0.5);
    expect(find.text("That's not it — try again!"), findsOneWidget);

    const points = <Point<double>>[
      Point<double>(0.375, 0.1666666667),
      Point<double>(0.125, 0.5),
      Point<double>(0.875, 0.5),
      Point<double>(0.375, 0.8333333333),
      Point<double>(0.875, 0.8333333333),
    ];

    for (final p in points) {
      await tapNorm(p.x, p.y);
    }

    expect(find.text('Great job!'), findsOneWidget);
    expect(find.textContaining('Earned '), findsOneWidget);

    await tester.tap(find.text('Play again'));
    await tester.pumpAndSettle();

    expect(find.text('Find all 5 differences'), findsOneWidget);
  });

  testWidgets('maze can reach finish and show reward dialog', (tester) async {
    final progress = await progressFor('kid-games-maze');

    await tester.pumpWidget(app(GamesScreen(age: 4, progress: progress)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Little maze'));
    await tester.pumpAndSettle();

    Future<void> move(String label, int times) async {
      for (var i = 0; i < times; i++) {
        await tester.tap(find.bySemanticsLabel(label));
        await tester.pumpAndSettle();
      }
    }

    await move('Move right', 4);
    await move('Move down', 4);
    await move('Move left', 1);

    expect(find.text('You did it!'), findsOneWidget);
    expect(find.textContaining('Earned '), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Mini Games'), findsOneWidget);
  });
}
