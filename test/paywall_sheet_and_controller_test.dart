import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/core/l10n/app_localizations.dart';
import 'package:magic_sticker_island/core/subscription/paywall_controller.dart';
import 'package:magic_sticker_island/core/subscription/paywall_sheet.dart';
import 'package:magic_sticker_island/core/subscription/subscription_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSubscriptionManager extends SubscriptionManager {
  _FakeSubscriptionManager({
    this.offline = false,
    this.purchaseResult = false,
    this.restoreResult = false,
    this.throwOnPurchase = false,
  });

  bool offline;
  bool purchaseResult;
  bool restoreResult;
  bool throwOnPurchase;

  int purchaseCalls = 0;
  int restoreCalls = 0;

  @override
  bool get isOffline => offline;

  @override
  Future<bool> purchasePremium() async {
    purchaseCalls += 1;
    if (throwOnPurchase) throw Exception('purchase error');
    if (purchaseResult) debugSetPremium(true);
    return purchaseResult;
  }

  @override
  Future<bool> restorePurchases() async {
    restoreCalls += 1;
    if (restoreResult) debugSetPremium(true);
    return restoreResult;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppLocalizations.preload();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Widget hostApp() {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: SizedBox()),
    );
  }

  group('PaywallController', () {
    test('show/dismiss and auto-hide after premium', () {
      final sub = SubscriptionManager();
      final controller = PaywallController(sub);

      expect(controller.isVisible, isFalse);
      expect(controller.show(PaywallReason.lockedIsland), isTrue);
      expect(controller.isVisible, isTrue);
      expect(controller.reason, PaywallReason.lockedIsland);

      controller.dismiss();
      expect(controller.isVisible, isFalse);

      expect(controller.show(PaywallReason.portalDailyLimit), isTrue);
      sub.debugSetPremium(true);
      expect(controller.isVisible, isFalse);

      expect(controller.show(PaywallReason.additionalChildProfile), isFalse);
      controller.dispose();
      sub.dispose();
    });
  });

  group('PaywallSheet', () {
    testWidgets('maps reason text and allows later-dismiss', (tester) async {
      final sub = _FakeSubscriptionManager();
      await tester.pumpWidget(hostApp());

      final context = tester.element(find.byType(Scaffold));
      final future = showPaywall(
        context,
        reason: PaywallReason.secondDailyChallenge,
        subscription: sub,
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Free plan allows one daily challenge per day. Subscribe to play again.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Maybe later'));
      await tester.pumpAndSettle();
      expect(await future, isFalse);
    });

    testWidgets('purchase success returns true', (tester) async {
      final sub = _FakeSubscriptionManager(purchaseResult: true);
      await tester.pumpWidget(hostApp());

      final context = tester.element(find.byType(Scaffold));
      final future = showPaywall(
        context,
        reason: PaywallReason.lockedIsland,
        subscription: sub,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Subscribe now'));
      await tester.pumpAndSettle();

      expect(sub.purchaseCalls, 1);
      expect(await future, isTrue);
    });

    testWidgets('restore states: nothing and success', (tester) async {
      final first = _FakeSubscriptionManager(restoreResult: false);
      await tester.pumpWidget(hostApp());

      var context = tester.element(find.byType(Scaffold));
      var future = showPaywall(
        context,
        reason: PaywallReason.portalDailyLimit,
        subscription: first,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Restore purchase'));
      await tester.pumpAndSettle();

      expect(first.restoreCalls, 1);
      expect(find.text('No active subscription found'), findsOneWidget);

      await tester.tap(find.text('Maybe later'));
      await tester.pumpAndSettle();
      expect(await future, isFalse);

      final second = _FakeSubscriptionManager(restoreResult: true);
      context = tester.element(find.byType(Scaffold));
      future = showPaywall(
        context,
        reason: PaywallReason.dailyChallengeSticker,
        subscription: second,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Restore purchase'));
      await tester.pumpAndSettle();

      expect(await future, isTrue);
    });

    testWidgets('offline and failed purchase show snackbars', (tester) async {
      final sub = _FakeSubscriptionManager(
        offline: true,
        throwOnPurchase: true,
      );
      await tester.pumpWidget(hostApp());

      final context = tester.element(find.byType(Scaffold));
      final future = showPaywall(
        context,
        reason: PaywallReason.additionalChildProfile,
        subscription: sub,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Subscribe now'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'No internet connection. Please connect to the internet to subscribe or restore purchases.',
        ),
        findsWidgets,
      );

      sub.offline = false;
      await tester.tap(find.text('Subscribe now'));
      await tester.pumpAndSettle();

      expect(find.text('Purchase was not completed'), findsOneWidget);

      await tester.tap(find.text('Maybe later'));
      await tester.pumpAndSettle();
      expect(await future, isFalse);
    });
  });
}
