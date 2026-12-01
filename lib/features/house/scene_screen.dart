import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/progress/profile_progress_controller.dart';
import '../../core/widgets/empty_state.dart';
import '../profile/profile_controller.dart';
import 'scene_store.dart';
import 'scene_transform.dart';
import 'sticker_catalog.dart';

/// 通用貼紙佈置場景。
///
/// 大屋室內與其他已解鎖島嶼區域共用同一個編輯器：
/// - 拖拽移動、雙指旋轉
/// - 開啟「雙指縮放」後才可放大縮小
/// - 拖到垃圾桶並確認後移除
/// - 「最近使用」保留最新 10 張
class SceneScreen extends StatefulWidget {
  const SceneScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.catalog,
    required this.sceneId,
    required this.titleKey,
    this.backgroundAsset,
    this.fallbackEmoji = '🏝️',
    this.fallbackColors = const [Color(0xFF9BE7FF), Color(0xFFFFF3B0)],
  });

  final ChildProfile profile;
  final ProfileProgressController progress;
  final StickerCatalog catalog;
  final String sceneId;
  final String titleKey;
  final String? backgroundAsset;
  final String fallbackEmoji;
  final List<Color> fallbackColors;

  @override
  State<SceneScreen> createState() => _SceneScreenState();
}

class _SceneScreenState extends State<SceneScreen> {
  final GlobalKey _canvasKey = GlobalKey();

  SceneStore? _store;
  List<PlacedSticker> _items = <PlacedSticker>[];
  bool _zoomEnabled = false;
  bool _trayOpen = false;
  String _trayTab = 'recent';

  /// 拖拽中的暫存狀態（避免每格畫面都寫入儲存）。
  int? _dragIndex;
  double _startScale = 1;
  double _startRotation = 0;
  Offset _startFocal = Offset.zero;
  double _startDx = 0;
  double _startDy = 0;
  Rect? _trashRect;

  /// 目前是否正把貼紙拖到垃圾桶上方（用來高亮提示）。
  bool _overTrash = false;

  static const double _baseStickerSize = 92;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = await SceneStore.load(
      profileId: widget.profile.id,
      sceneId: widget.sceneId,
    );
    if (!mounted) return;
    setState(() {
      _store = store;
      _items = store.placed;
    });
  }

  String _localeCode() => widget.profile.mainLanguage;

  Future<void> _addSticker(String stickerId) async {
    final store = _store;
    if (store == null) return;
    await store.addSticker(stickerId);
    if (!mounted) return;
    setState(() => _items = store.placed);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// 點擊貼紙欄的貼紙：免費或已擁有就直接貼上，否則先走購買流程。
  Future<void> _tapSticker(StickerItem item) async {
    final price = widget.catalog.priceFor(item.id);
    final owned = price <= 0 || widget.progress.isStickerOwned(item.id);
    if (owned) {
      await _addSticker(item.id);
      return;
    }

    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.t('buyStickerTitle')),
        content: Text(
          l10n.t('buyStickerBody', args: {'cost': price.toString()}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.t('buy')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await widget.progress.purchaseSticker(id: item.id, cost: price);
    if (!mounted) return;
    if (!ok) {
      final short = price - widget.progress.coins;
      _toast(l10n.t('unlockShortfall', args: {'short': short.toString()}));
      return;
    }
    setState(() {});
    await _addSticker(item.id);
  }

  Future<void> _removeSticker(int index) async {
    final store = _store;
    if (store == null) return;
    await store.removeAt(index);
    if (!mounted) return;
    setState(() => _items = store.placed);
  }

  Future<void> _commitPlacement(int index) async {
    final store = _store;
    if (store == null || index >= _items.length) return;
    await store.updatePlacement(index, _items[index]);
  }

  /// 判斷全域座標是否落在垃圾桶區域上（用於拖放刪除）。
  bool _isOverTrash(Offset globalPoint) {
    final canvasBox =
        _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    final trash = _trashRect;
    if (canvasBox == null || trash == null) return false;
    return trash.contains(canvasBox.globalToLocal(globalPoint));
  }

  void _confirmDelete(int index, String name) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.t('deleteStickerTitle')),
        content: Text(l10n.t('deleteStickerBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _removeSticker(index);
            },
            child: Text(l10n.t('delete')),
          ),
        ],
      ),
    );
  }

  StickerItem? _itemFor(String stickerId) => widget.catalog.byId(stickerId);

  Widget _stickerVisual(StickerItem? item, double size) {
    if (item == null) return SizedBox(width: size, height: size);
    return Image.asset(
      item.asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(item.emoji, style: TextStyle(fontSize: size * 0.6)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final store = _store;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t(widget.titleKey)),
        actions: [
          IconButton(
            tooltip: l10n.t('zoomToggle'),
            onPressed: () => setState(() => _zoomEnabled = !_zoomEnabled),
            icon: Icon(
              _zoomEnabled ? Icons.zoom_in : Icons.zoom_out_map,
              color: _zoomEnabled ? const Color(0xFFFF6B6B) : null,
            ),
          ),
        ],
      ),
      body: store == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = Size(constraints.maxWidth, constraints.maxHeight);
                      return Stack(
                        key: _canvasKey,
                        children: [
                          Positioned.fill(child: _buildBackground()),
                          if (_items.isEmpty)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: Center(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: EmptyState(
                                      compact: true,
                                      icon: Icons.sticky_note_2_outlined,
                                      title: l10n.t('emptySceneTitle'),
                                      message: l10n.t('emptySceneBody'),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          for (var index = 0; index < _items.length; index++)
                            _buildSticker(index, size),
                          Positioned(
                            right: 16,
                            bottom: _trayOpen ? 16 : 16,
                            child: _buildZoomBadge(l10n),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  child: _trayOpen ? _buildTray(l10n) : const SizedBox.shrink(),
                ),
              ],
            ),
      floatingActionButton: store == null
          ? null
          : FloatingActionButton(
              backgroundColor: const Color(0xFFFFD93D),
              foregroundColor: const Color(0xFF4A3728),
              onPressed: () => setState(() => _trayOpen = !_trayOpen),
              child: Icon(_trayOpen ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up),
            ),
    );
  }

  Widget _buildZoomBadge(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _zoomEnabled
            ? const Color(0xFF6BCB77).withValues(alpha: 0.9)
            : Colors.black45,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        l10n.t(_zoomEnabled ? 'zoomOn' : 'zoomOff'),
        style: const TextStyle(color: Color(0xFF4A3728), fontSize: 12),
      ),
    );
  }

  Widget _buildBackground() {
    final asset = widget.backgroundAsset;
    if (asset == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.fallbackColors,
          ),
        ),
        child: Center(
          child: Text(widget.fallbackEmoji, style: const TextStyle(fontSize: 120)),
        ),
      );
    }
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.fallbackColors,
          ),
        ),
        child: Center(
          child: Text(widget.fallbackEmoji, style: const TextStyle(fontSize: 120)),
        ),
      ),
    );
  }

  /// 已放置貼紙的視覺尺寸計算；最小命中區域仍透過 [_minTouchSize] 維持 ≥48dp。
  static const double _minTouchSize = 48;

  Widget _buildSticker(int index, Size canvas) {
    final sticker = _items[index];
    final item = _itemFor(sticker.stickerId);
    final visualSize = _baseStickerSize * sticker.scale;
    final hitSize = visualSize < _minTouchSize ? _minTouchSize : visualSize;

    return Positioned(
      left: sticker.dx * canvas.width - hitSize / 2,
      top: sticker.dy * canvas.height - hitSize / 2,
      width: hitSize,
      height: hitSize,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: (details) {
          setState(() {
            _dragIndex = index;
            _startScale = sticker.scale;
            _startRotation = sticker.rotation;
            _startDx = sticker.dx;
            _startDy = sticker.dy;
            _startFocal = details.focalPoint;
          });
        },
        onScaleUpdate: (details) {
          if (_dragIndex != index) return;
          final delta = details.focalPoint - _startFocal;
          final overTrash = _isOverTrash(details.focalPoint);
          final scale = SceneTransform.nextScale(
            zoomEnabled: _zoomEnabled,
            startScale: _startScale,
            gestureScale: details.scale,
          );
          final rotation = SceneTransform.nextRotation(
            pointerCount: details.pointerCount,
            startRotation: _startRotation,
            gestureRotation: details.rotation,
          );

          setState(() {
            _items = [..._items];
            _items[index] = sticker.copyWith(
              dx: (_startDx + delta.dx / canvas.width).clamp(0.02, 0.98),
              dy: (_startDy + delta.dy / canvas.height).clamp(0.05, 0.95),
              scale: scale,
              rotation: rotation,
            );
            _overTrash = overTrash;
          });
        },
        onScaleEnd: (details) async {
          if (_dragIndex != index) return;
          final overTrash = _overTrash;
          _dragIndex = null;
          setState(() {
            _overTrash = false;
            if (overTrash) {
              // 拖到垃圾桶只是觸發刪除，不是真的移動；取消時還原到原位。
              _items = [..._items];
              _items[index] = _items[index].copyWith(
                dx: _startDx,
                dy: _startDy,
                scale: _startScale,
                rotation: _startRotation,
              );
            }
          });
          if (overTrash) {
            _confirmDelete(index, item?.nameFor(_localeCode()) ?? '');
            return;
          }
          await _commitPlacement(index);
        },
        child: Center(
          child: Transform.rotate(
            angle: sticker.rotation,
            child: _stickerVisual(item, visualSize),
          ),
        ),
      ),
    );
  }

  Widget _buildTray(AppLocalizations l10n) {
    final locale = _localeCode();
    final store = _store!;

    final tabs = <MapEntry<String, String>>[
      MapEntry('recent', l10n.t('tabRecent')),
      for (final category in widget.catalog.categories)
        MapEntry(category.id, category.nameFor(locale)),
      MapEntry('all', l10n.t('tabAll')),
    ];

    final visible = <StickerItem>[];
    if (_trayTab == 'recent') {
      for (final id in store.recentIds) {
        final item = widget.catalog.byId(id);
        if (item != null) visible.add(item);
      }
    } else if (_trayTab == 'all') {
      visible.addAll(widget.catalog.all);
    } else {
      visible.addAll(
        widget.catalog.all.where((item) => item.category == _trayTab),
      );
    }

    return Container(
      height: 220,
      decoration: const BoxDecoration(
        color: Color(0xFFFFF8E7),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final tab = tabs[index];
                final selected = _trayTab == tab.key;
                return ChoiceChip(
                  label: Text(tab.value),
                  selected: selected,
                  selectedColor: const Color(0xFFFFD93D),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _trayTab = tab.key),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: visible.isEmpty
                ? _buildEmptyTray(l10n)
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: visible.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final item = visible[index];
                      final price = widget.catalog.priceFor(item.id);
                      final owned =
                          price <= 0 || widget.progress.isStickerOwned(item.id);
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _tapSticker(item),
                        child: Container(
                          width: 96,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFFFFD93D),
                              width: 2,
                            ),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    _stickerVisual(item, 56),
                                    if (!owned)
                                      Positioned(
                                        right: 0,
                                        bottom: 0,
                                        child: Text(
                                          '🔒$price',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.nameFor(locale),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF4A3728),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          _buildTrashZone(l10n),
        ],
      ),
    );
  }

  Widget _buildEmptyTray(AppLocalizations l10n) {
    final catalogEmpty = widget.catalog.all.isEmpty;
    final String title;
    if (catalogEmpty) {
      title = l10n.t('emptyCatalogStickers');
    } else if (_trayTab == 'recent') {
      title = l10n.t('emptyRecentStickers');
    } else {
      title = l10n.t('emptyStickers');
    }
    return EmptyState(
      compact: true,
      icon: Icons.sticky_note_2_outlined,
      title: title,
    );
  }

  Widget _buildTrashZone(AppLocalizations l10n) {
    return Builder(
      builder: (context) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final box = context.findRenderObject() as RenderBox?;
          final canvasBox = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
          if (box == null || canvasBox == null) return;
          final topLeft = canvasBox.globalToLocal(box.localToGlobal(Offset.zero));
          final rect = topLeft & box.size;
          if (_trashRect != rect) _trashRect = rect;
        });

        return Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _overTrash
                ? const Color(0xFFFF6B6B).withValues(alpha: 0.34)
                : const Color(0xFFFF6B6B).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFFF6B6B)
                  .withValues(alpha: _overTrash ? 1.0 : 0.5),
              width: _overTrash ? 2.5 : 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/ui/icon_trash.png',
                width: 26,
                height: 26,
                errorBuilder: (_, __, ___) => const Text('🗑️'),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.t('deleteStickerBody'),
                style: const TextStyle(fontSize: 12, color: Color(0xFF4A3728)),
              ),
            ],
          ),
        );
      },
    );
  }
}
