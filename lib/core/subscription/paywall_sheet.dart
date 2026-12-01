import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'paywall_controller.dart';
import 'subscription_manager.dart';

/// 顯示付費牆。回傳 true 表示本次操作後已成為 Premium。
Future<bool> showPaywall(
  BuildContext context, {
  required PaywallReason reason,
  required SubscriptionManager subscription,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => PaywallSheet(reason: reason, subscription: subscription),
  );
  return result ?? false;
}

/// 幼兒家長導向的訂閱說明面板。
class PaywallSheet extends StatefulWidget {
  const PaywallSheet({
    super.key,
    required this.reason,
    required this.subscription,
  });

  final PaywallReason reason;
  final SubscriptionManager subscription;

  @override
  State<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<PaywallSheet> {
  bool _busy = false;

  String _reasonKey() {
    switch (widget.reason) {
      case PaywallReason.lockedIsland:
        return 'paywallLockedIsland';
      case PaywallReason.additionalChildProfile:
        return 'paywallAdditionalChild';
      case PaywallReason.dailyChallengeSticker:
        return 'paywallSticker';
      case PaywallReason.portalDailyLimit:
        return 'paywallPortalLimit';
      case PaywallReason.secondDailyChallenge:
        return 'paywallSecondDaily';
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _purchase() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    if (widget.subscription.isOffline) {
      _toast(l10n.t('paywallOffline'));
      return;
    }
    setState(() => _busy = true);
    try {
      final premium = await widget.subscription.purchasePremium();
      if (!mounted) return;
      if (premium) {
        Navigator.of(context).pop(true);
      } else {
        _toast(l10n.t('paywallPurchaseFailed'));
      }
    } catch (error) {
      if (!mounted) return;
      _toast(
        widget.subscription.isOffline
            ? l10n.t('paywallOffline')
            : l10n.t('paywallPurchaseFailed'),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    if (widget.subscription.isOffline) {
      _toast(l10n.t('paywallOffline'));
      return;
    }
    setState(() => _busy = true);
    try {
      final premium = await widget.subscription.restorePurchases();
      if (!mounted) return;
      _toast(l10n.t(premium ? 'paywallRestored' : 'paywallRestoreNothing'));
      if (premium) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      _toast(
        widget.subscription.isOffline
            ? l10n.t('paywallOffline')
            : l10n.t('paywallPurchaseFailed'),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFFF8E7),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFF4A3728).withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.t('paywallTitle'),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: const Color(0xFF4A3728),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.t(_reasonKey()),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: const Color(0xFF4A3728),
              ),
            ),
            const SizedBox(height: 20),
            AnimatedBuilder(
              animation: widget.subscription,
              builder: (context, _) {
                if (!widget.subscription.isOffline) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3CD),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFC107)),
                    ),
                    child: Row(
                      children: [
                        const Text('📡 '),
                        Expanded(
                          child: Text(
                            l10n.t('paywallOffline'),
                            style: const TextStyle(
                              color: Color(0xFF4A3728),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            ..._benefits(l10n).map(
              (line) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('✨ '),
                    Expanded(
                      child: Text(
                        line,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF4A3728),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _busy ? null : _purchase,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF6B6B),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      l10n.t('paywallSubscribe'),
                      style: const TextStyle(fontSize: 18),
                    ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _busy ? null : _restore,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(l10n.t('paywallRestore')),
                ),
                TextButton(
                  onPressed: _busy ? null : () => Navigator.of(context).pop(false),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(l10n.t('paywallLater')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<String> _benefits(AppLocalizations l10n) => [
        l10n.t('paywallBenefitProfiles'),
        l10n.t('paywallBenefitIsland'),
        l10n.t('paywallBenefitPortal'),
        l10n.t('paywallBenefitDouble'),
        l10n.t('paywallBenefitStickers'),
      ];
}
