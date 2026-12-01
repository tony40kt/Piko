import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/progress/profile_progress_controller.dart';
import '../../core/subscription/paywall_controller.dart';
import '../../core/subscription/paywall_sheet.dart';
import '../../core/subscription/subscription_manager.dart';
import '../../core/widgets/empty_state.dart';
import '../games/games_screen.dart';
import '../house/scene_screen.dart';
import '../house/sticker_catalog.dart';
import '../profile/profile_controller.dart';
import '../profile/profile_screens.dart';
import '../quiz/quiz_controller.dart';
import '../quiz/quiz_screens.dart';

/// 撜嗅飲銝?銝????@immutable
class IslandZone {
  const IslandZone({
    required this.index,
    required this.nameKey,
    required this.cost,
    required this.sceneId,
    required this.alignment,
    required this.fallbackEmoji,
    required this.fallbackColors,
    this.backgroundAsset,
  });

  final int index;
  final String nameKey;
  final int cost;
  final String sceneId;
  final Alignment alignment;
  final String fallbackEmoji;
  final List<Color> fallbackColors;
  final String? backgroundAsset;
}

/// 主畫面：貼貼島地圖。
class IslandScreen extends StatefulWidget {
  const IslandScreen({
    super.key,
    required this.profile,
    required this.profileController,
    required this.quizController,
    required this.subscription,
    required this.onSwitchProfile,
  });

  final ChildProfile profile;
  final ProfileController profileController;
  final QuizController quizController;
  final SubscriptionManager subscription;
  final VoidCallback onSwitchProfile;

  @override
  State<IslandScreen> createState() => _IslandScreenState();
}

class _IslandScreenState extends State<IslandScreen> {
  ProfileProgressController? _progress;
  StickerCatalog? _catalog;

  static const List<IslandZone> zones = [
    IslandZone(
      index: 0,
      nameKey: 'zone0Name',
      cost: 0,
      sceneId: 'house',
      alignment: Alignment(0.0, 0.45),
      fallbackEmoji: '🏠',
      fallbackColors: [Color(0xFFFFE6A7), Color(0xFFFFC9A3)],
      backgroundAsset: 'assets/images/map/house_interior.png',
    ),
    IslandZone(
      index: 1,
      nameKey: 'zone1Name',
      cost: 150,
      sceneId: 'beach',
      alignment: Alignment(-0.72, 0.62),
      fallbackEmoji: '🏖️',
      fallbackColors: [Color(0xFFFFF0B3), Color(0xFF9BE7FF)],
    ),
    IslandZone(
      index: 2,
      nameKey: 'zone2Name',
      cost: 300,
      sceneId: 'forest',
      alignment: Alignment(-0.65, -0.55),
      fallbackEmoji: '🌳',
      fallbackColors: [Color(0xFFB8F2C9), Color(0xFF6BCB77)],
    ),
    IslandZone(
      index: 3,
      nameKey: 'zone3Name',
      cost: 200,
      sceneId: 'pier',
      alignment: Alignment(0.72, 0.6),
      fallbackEmoji: '⛵',
      fallbackColors: [Color(0xFFFFD1DC), Color(0xFFB197FC)],
    ),
    IslandZone(
      index: 4,
      nameKey: 'zone4Name',
      cost: 500,
      sceneId: 'sky',
      alignment: Alignment(0.66, -0.62),
      fallbackEmoji: '☁️',
      fallbackColors: [Color(0xFFE3F2FF), Color(0xFFB197FC)],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // ???仿脣漲嚗UD ?閬?嚗票蝝?隞仿銝甇伐?
    final progress = await ProfileProgressController.load(
      profileId: widget.profile.id,
      subscriptionManager: widget.subscription,
    );
    if (!mounted) return;
    setState(() => _progress = progress);

    try {
      final catalog = await StickerCatalog.load();
      if (!mounted) return;
      setState(() => _catalog = catalog);
    } catch (_) {
      // 貼紙目錄缺失時仍然可以玩題目，只係入唔到佈置場景。
    }
  }

  Future<StickerCatalog?> _ensureCatalog() async {
    if (_catalog != null) return _catalog;
    try {
      final catalog = await StickerCatalog.load();
      if (mounted) setState(() => _catalog = catalog);
      return catalog;
    } catch (_) {
      return null;
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openZone(IslandZone zone) async {
    final l10n = AppLocalizations.of(context);
    final progress = _progress!;

    if (!progress.isZoneUnlocked(zone.index)) {
      // M5 ? 2嚗??圾?惇 Premium嚗?鞎餌?暺?喳?隞祥??
      if (!widget.subscription.gate.canUnlockZone()) {
        await showPaywall(
          context,
          reason: PaywallReason.lockedIsland,
          subscription: widget.subscription,
        );
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.t('unlockTitle')),
          content: Text(
            l10n.t('unlockBody', args: {
              'cost': zone.cost.toString(),
              'zone': l10n.t(zone.nameKey),
            }),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.t('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.t('unlock')),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      final unlocked = await progress.unlockZone(
        index: zone.index,
        cost: zone.cost,
      );
      if (!mounted) return;
      if (!unlocked) {
        final short = zone.cost - progress.coins;
        _toast(l10n.t('unlockShortfall', args: {'short': short.toString()}));
        return;
      }
      _toast(
        l10n.t('unlockedToast', args: {'zone': l10n.t(zone.nameKey)}),
      );
      setState(() {});
    }

    final catalog = await _ensureCatalog();
    if (!mounted) return;
    if (catalog == null) {
      _toast(l10n.t('errorGeneric'));
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SceneScreen(
          profile: widget.profile,
          progress: progress,
          catalog: catalog,
          sceneId: zone.sceneId,
          titleKey: zone.nameKey,
          backgroundAsset: zone.backgroundAsset,
          fallbackEmoji: zone.fallbackEmoji,
          fallbackColors: zone.fallbackColors,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openPortal() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PortalScreen(
          profile: widget.profile,
          quizController: widget.quizController,
          progress: _progress!,
          subscription: widget.subscription,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openDaily() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DailyChallengeScreen(
          profile: widget.profile,
          quizController: widget.quizController,
          progress: _progress!,
          subscription: widget.subscription,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openGames() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GamesScreen(
          age: QuizController.ageFromDob(widget.profile.dob),
          progress: _progress!,
        ),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileSettingsScreen(
          profile: widget.profile,
          profileController: widget.profileController,
          subscription: widget.subscription,
          onSwitchProfile: widget.onSwitchProfile,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progress = _progress;

    return Scaffold(
      backgroundColor: const Color(0xFF9BD9FF),
      body: progress == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  _buildHud(l10n, progress),
                  Expanded(
                    child: zones.isEmpty
                        ? EmptyState(
                            icon: Icons.explore_off_outlined,
                            title: l10n.t('emptyIslandTitle'),
                            message: l10n.t('emptyIslandBody'),
                          )
                        : Stack(
                            children: [
                              Positioned.fill(child: _buildMap()),
                              for (final zone in zones)
                                Align(
                                  alignment: zone.alignment,
                                  child: _buildZoneChip(l10n, progress, zone),
                                ),
                            ],
                          ),
                  ),
                  _buildActionBar(l10n),
                ],
              ),
            ),
    );
  }

  Widget _buildHud(AppLocalizations l10n, ProfileProgressController progress) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFFFD93D),
            child: Text(
              widget.profile.name.isEmpty
                  ? '🐑'
                  : widget.profile.name.characters.first,
              style: const TextStyle(color: Color(0xFF4A3728)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.profile.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF4A3728),
              ),
            ),
          ),
          _buildCoinPill(l10n, progress.coins),
          const SizedBox(width: 6),
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings, color: Color(0xFF4A3728)),
            tooltip: l10n.t('settingsTitle'),
          ),
        ],
      ),
    );
  }

  Widget _buildCoinPill(AppLocalizations l10n, int coins) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFD93D), width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/ui/icon_coin.png',
            width: 22,
            height: 22,
            errorBuilder: (_, __, ___) =>
                const Text('🪙', style: TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 6),
          Text(
            '$coins',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: Color(0xFF4A3728),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    return Image.asset(
      'assets/images/map/map_base.png',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7FD8FF), Color(0xFFBFF0C4)],
          ),
        ),
      ),
    );
  }

  Widget _buildZoneChip(
    AppLocalizations l10n,
    ProfileProgressController progress,
    IslandZone zone,
  ) {
    final unlocked = progress.isZoneUnlocked(zone.index);
    final zoneName = l10n.t(zone.nameKey);
    final label = unlocked
        ? zoneName
        : '$zoneName, ${l10n.t('zoneLocked')}, '
            '${l10n.t('unlockCost', args: {'cost': zone.cost.toString()})}';

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => _openZone(zone),
        child: Container(
          width: 112,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: unlocked
                ? Colors.white.withValues(alpha: 0.92)
                : const Color(0x884A3728),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color:
                  unlocked ? const Color(0xFF6BCB77) : const Color(0xFF4A3728),
              width: 2.5,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) =>
                    FadeTransition(opacity: animation, child: child),
                child: unlocked
                    ? Text(
                        zone.fallbackEmoji,
                        key: const ValueKey<String>('unlocked'),
                        style: const TextStyle(fontSize: 26),
                      )
                    : Image.asset(
                        'assets/images/map/map_zone_${zone.sceneId}_cloud.png',
                        key: const ValueKey<String>('locked'),
                        width: 54,
                        height: 40,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Text(
                          '🔒',
                          style: TextStyle(fontSize: 26),
                        ),
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.t(zone.nameKey),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: unlocked ? const Color(0xFF4A3728) : Colors.white,
                ),
              ),
              if (!unlocked)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    l10n.t('unlockCost', args: {'cost': zone.cost.toString()}),
                    style: const TextStyle(fontSize: 10, color: Colors.white70),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionBar(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7).withValues(alpha: 0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _actionButton(
              icon: Icons.explore,
              label: l10n.t('portalAdventure'),
              color: const Color(0xFFFF6B6B),
              onTap: _openPortal,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _actionButton(
              icon: Icons.directions_boat,
              label: l10n.t('portalDaily'),
              color: const Color(0xFF2E6BD0),
              onTap: _openDaily,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _actionButton(
              icon: Icons.extension,
              label: l10n.t('gamesTitle'),
              color: const Color(0xFF6BCB77),
              onTap: _openGames,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Icon(icon, color: const Color(0xFF4A3728), size: 22),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    color: Color(0xFF4A3728),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
