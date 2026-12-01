import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/progress/profile_progress_controller.dart';
import 'game_rewards.dart';
import 'maze_data.dart';
import 'spot_diff_data.dart';

/// 小遊戲選單。
class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key, required this.age, required this.progress});

  final int age;

  /// 學習幣進度控制器（遊戲獎勵發放走呢度）。
  final ProfileProgressController progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF3FFF6),
      appBar: AppBar(
        title: Text(l10n.t('gamesTitle')),
        backgroundColor: const Color(0xFF6BCB77),
        foregroundColor: const Color(0xFF4A3728),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _card(
            context,
            emoji: '🔍',
            title: l10n.t('gameFindDiff'),
            color: const Color(0xFFFFA45B),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    FindDifferenceScreen(age: age, progress: progress),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _card(
            context,
            emoji: '🧩',
            title: l10n.t('gameMaze'),
            color: const Color(0xFF2E6BD0),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => MazeScreen(age: age, progress: progress),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context, {
    required String emoji,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(22),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 44)),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF4A3728),
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Color(0xFF4A3728),
                size: 30,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 找不同：左右兩張圖，點擊對照圖上與原圖不同的位置。
///
/// 差異點以正規化座標表示，點擊落在命中半徑內即判定找到；
/// 答錯會顯示提示。全部找齊後經 [ProfileProgressController] 發放獎勵。
class FindDifferenceScreen extends StatefulWidget {
  const FindDifferenceScreen({
    super.key,
    required this.age,
    required this.progress,
  });

  final int age;
  final ProfileProgressController progress;

  @override
  State<FindDifferenceScreen> createState() => _FindDifferenceScreenState();
}

class _FindDifferenceScreenState extends State<FindDifferenceScreen> {
  static const SpotDiffLevel _level = spotDiffLevel;

  /// 本次（依年齡過濾後）要尋找的差異點。
  late List<DiffPoint> _targets;

  /// 已找到的差異格索引。
  final Set<int> _foundCells = <int>{};

  int get _columns => _level.columns;
  int get _rows => _level.rows;

  /// 每格最小觸控尺寸（Material 無障礙建議 48dp）。
  static const double _minCellSize = 48;

  /// 格與格之間的間距（與 [_grid] 的 spacing 保持一致）。
  static const double _gridSpacing = 6;

  /// 並排（左右兩張圖）時，每格仍 ≥48dp 才採用並排；
  /// 否則改成上下排列，讓單張圖佔滿整列寬度、格子夠大。
  bool _fitsSideBySide(double maxWidth) {
    // 並排時可用寬度 = 螢幕寬 - 左右 padding(16*2) - 中間間距(8)。
    final boardWidth = (maxWidth - 40) / 2;
    final cellWidth = (boardWidth - (_columns - 1) * _gridSpacing) / _columns;
    return cellWidth >= _minCellSize;
  }

  /// 命中半徑：半格（以較長的一邊為準），寬鬆但唔會跨到隔壁格。
  double get _hitRadius => 0.5 / (_columns > _rows ? _columns : _rows);

  @override
  void initState() {
    super.initState();
    _restart();
  }

  void _restart() {
    _targets = _level.activeDifferences(widget.age);
    _foundCells.clear();
  }

  void _handleTap(Offset localPosition, double width, double height) {
    if (_foundCells.length == _targets.length) return;

    final tapX = (localPosition.dx / width).clamp(0.0, 1.0).toDouble();
    final tapY = (localPosition.dy / height).clamp(0.0, 1.0).toDouble();

    final index = hitDifferenceIndex(
      tapX: tapX,
      tapY: tapY,
      radius: _hitRadius,
      targets: _targets,
    );

    if (index < 0) {
      _showWrongHint();
      return;
    }

    final cell = _level.cellIndexAt(_targets[index]);
    if (_foundCells.contains(cell)) return;

    setState(() => _foundCells.add(cell));
    if (_foundCells.length == _targets.length) {
      _complete();
    }
  }

  void _showWrongHint() {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.t('wrongHint')),
          duration: const Duration(milliseconds: 900),
        ),
      );
  }

  Future<void> _complete() async {
    final reward = await widget.progress.grantMiniGameReward(
      gameId: findDiffGameId,
      baseReward: findDiffBaseReward,
    );
    if (!mounted) return;
    _showWinDialog(reward);
  }

  void _showWinDialog(int reward) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.t('findDiffDone')),
        content: Text(
          reward > 0
              ? l10n.t('coinsEarnedLabel', args: {'amount': reward.toString()})
              : l10n.t('gameRewardCapped'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              setState(_restart);
            },
            child: Text(l10n.t('restart')),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pop();
            },
            child: Text(l10n.t('back')),
          ),
        ],
      ),
    );
  }

  /// 左邊原圖（不可點）／右邊對照圖（可點）。
  ///
  /// 每個遊戲面板以單一 Semantics 節點呈現（image + label + hint），
  /// 讓 TalkBack / VoiceOver 能辨識並朗讀面板用途，而唔會逐格唸出 emoji。
  Widget _board(bool interactive) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      image: true,
      label: interactive
          ? l10n.t('findDiffCompareLabel')
          : l10n.t('findDiffOriginalLabel'),
      hint: interactive ? l10n.t('findDiffCompareHint') : null,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: _columns / _rows,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: interactive
                  ? (details) =>
                      _handleTap(details.localPosition, width, height)
                  : null,
              child: _grid(interactive),
            );
          },
        ),
      ),
    );
  }

  Widget _grid(bool interactive) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _columns,
        mainAxisSpacing: _gridSpacing,
        crossAxisSpacing: _gridSpacing,
      ),
      itemCount: _level.cellCount,
      itemBuilder: (context, index) {
        final isFound = interactive && _foundCells.contains(index);
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  isFound ? const Color(0xFFFF6B6B) : const Color(0xFFE0D6C2),
              width: isFound ? 3 : 1.5,
            ),
          ),
          child: Center(
            child: Text(
              interactive ? _level.compare[index] : _level.original[index],
              style: const TextStyle(fontSize: 34),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: Text(l10n.t('gameFindDiff')),
        backgroundColor: const Color(0xFFFFA45B),
        foregroundColor: const Color(0xFF4A3728),
        actions: [
          IconButton(
            onPressed: () => setState(_restart),
            icon: const Icon(Icons.refresh),
            tooltip: l10n.t('restart'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.t(
              'findDiffHint',
              args: {'count': _targets.length.toString()},
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF4A3728),
            ),
          ),
          const SizedBox(height: 12),
          // 窄螢幕若並排會讓格子 <48dp，改為上下排列以符合無障礙觸控目標。
          LayoutBuilder(
            builder: (context, constraints) {
              final original = _board(false);
              final compare = _board(true);
              if (_fitsSideBySide(constraints.maxWidth)) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: original),
                    const SizedBox(width: 8),
                    Expanded(child: compare),
                  ],
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  original,
                  const SizedBox(height: 8),
                  compare,
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            excludeSemantics: true,
            label: l10n.t(
              'findDiffProgressLabel',
              args: {
                'found': _foundCells.length.toString(),
                'total': _targets.length.toString(),
              },
            ),
            child: Text(
              '${_foundCells.length} / ${_targets.length}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFFFF6B6B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 2D 迷宮：用 D-Pad 移動，撞牆會被擋住，到終點發放獎勵。
class MazeScreen extends StatefulWidget {
  const MazeScreen({super.key, required this.age, required this.progress});

  final int age;
  final ProfileProgressController progress;

  @override
  State<MazeScreen> createState() => _MazeScreenState();
}

class _MazeScreenState extends State<MazeScreen> {
  late MazeGame _game;

  @override
  void initState() {
    super.initState();
    _game = MazeGame(mazeMapForAge(widget.age));
  }

  void _restart() {
    setState(() => _game.reset());
  }

  void _move(int deltaRow, int deltaColumn) {
    if (_game.won) return;
    if (!_game.move(deltaRow, deltaColumn)) return;
    setState(() {});
    if (_game.won) {
      _complete();
    }
  }

  Future<void> _complete() async {
    final reward = await widget.progress.grantMiniGameReward(
      gameId: mazeGameId,
      baseReward: mazeBaseReward,
    );
    if (!mounted) return;
    _showWinDialog(reward);
  }

  void _showWinDialog(int reward) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.t('mazeWin')),
        content: Text(
          reward > 0
              ? l10n.t('coinsEarnedLabel', args: {'amount': reward.toString()})
              : l10n.t('gameRewardCapped'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _restart();
            },
            child: Text(l10n.t('restart')),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pop();
            },
            child: Text(l10n.t('back')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final map = _game.map;
    final rows = map.rows;
    final columns = map.columns;

    return Scaffold(
      backgroundColor: const Color(0xFFEFF6FF),
      appBar: AppBar(
        title: Text(l10n.t('gameMaze')),
        backgroundColor: const Color(0xFF4D96FF),
        foregroundColor: const Color(0xFF1A1410),
        actions: [
          IconButton(
            onPressed: _restart,
            icon: const Icon(Icons.refresh),
            tooltip: l10n.t('restart'),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          Text(
            l10n.t('mazeHint'),
            style: const TextStyle(color: Color(0xFF4A3728)),
          ),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: columns / rows,
                child: Semantics(
                  label: l10n.t('mazeBoardLabel'),
                  hint: l10n.t('mazeBoardHint'),
                  value: l10n.t(
                    'mazePositionValue',
                    args: {
                      'row': (_game.row + 1).toString(),
                      'column': (_game.column + 1).toString(),
                    },
                  ),
                  liveRegion: true,
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                      ),
                      itemCount: rows * columns,
                      itemBuilder: (context, index) {
                        final row = index ~/ columns;
                        final column = index % columns;
                        final cell = map.grid[row][column];
                        final isPlayer =
                            row == _game.row && column == _game.column;

                        Color color;
                        if (cell == '#') {
                          color = const Color(0xFF4A3728);
                        } else if (cell == 'E') {
                          color = const Color(0xFFFFD93D);
                        } else {
                          color = Colors.white;
                        }

                        return Container(
                          margin: const EdgeInsets.all(1),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: const Color(0xFFD8E4F0),
                              width: 0.5,
                            ),
                          ),
                          child: isPlayer
                              ? const Center(
                                  child: Text(
                                    '🐑',
                                    style: TextStyle(fontSize: 18),
                                  ),
                                )
                              : cell == 'E'
                                  ? const Center(
                                      child: Text(
                                        '🚩',
                                        style: TextStyle(fontSize: 16),
                                      ),
                                    )
                                  : null,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              children: [
                _dpad(Icons.keyboard_arrow_up, () => _move(-1, 0), l10n.t('moveUp')),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _dpad(Icons.keyboard_arrow_left, () => _move(0, -1), l10n.t('moveLeft')),
                    const SizedBox(width: 56),
                    _dpad(Icons.keyboard_arrow_right, () => _move(0, 1), l10n.t('moveRight')),
                  ],
                ),
                _dpad(Icons.keyboard_arrow_down, () => _move(1, 0), l10n.t('moveDown')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dpad(IconData icon, VoidCallback onTap, String label) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 56,
          height: 56,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: const Color(0xFF2E6BD0),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: Colors.white, size: 34),
        ),
      ),
    );
  }
}
