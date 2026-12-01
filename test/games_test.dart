import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/core/progress/profile_progress_controller.dart';
import 'package:magic_sticker_island/core/subscription/subscription_manager.dart';
import 'package:magic_sticker_island/features/games/game_rewards.dart';
import 'package:magic_sticker_island/features/games/maze_data.dart';
import 'package:magic_sticker_island/features/games/spot_diff_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('找不同', () {
    test('命中判定：點在差異點半徑內命中、圈外未命中', () {
      const targets = <DiffPoint>[DiffPoint(x: 0.5, y: 0.5)];

      // 正中心命中。
      expect(
        hitDifferenceIndex(tapX: 0.5, tapY: 0.5, radius: 0.2, targets: targets),
        0,
      );
      // 半徑內偏移仍命中。
      expect(
        hitDifferenceIndex(tapX: 0.6, tapY: 0.5, radius: 0.2, targets: targets),
        0,
      );
      // 超出半徑未命中。
      expect(
        hitDifferenceIndex(tapX: 0.8, tapY: 0.5, radius: 0.2, targets: targets),
        -1,
      );
    });

    test('年齡過濾：2–3 歲 3 個差異點、4–6 歲 5 個', () {
      expect(SpotDiffLevel.diffCountForAge(2), 3);
      expect(SpotDiffLevel.diffCountForAge(3), 3);
      expect(SpotDiffLevel.diffCountForAge(4), 5);
      expect(SpotDiffLevel.diffCountForAge(6), 5);

      expect(spotDiffLevel.activeDifferences(2).length, 3);
      expect(spotDiffLevel.activeDifferences(5).length, 5);
    });

    test('內建關卡的原圖與對照圖恰有 5 個差異', () {
      expect(spotDiffLevel.differences.length, 5);
      final diffCells = spotDiffLevel.differences
          .map(spotDiffLevel.cellIndexAt)
          .toSet();
      expect(diffCells.length, 5);
      for (final cell in diffCells) {
        expect(spotDiffLevel.original[cell], isNot(spotDiffLevel.compare[cell]));
      }
    });
  });

  group('迷宮', () {
    test('碰撞阻擋：撞牆回傳 false 且位置不變', () {
      final game = MazeGame(MazeMap(easyMazeGrid));
      final startRow = game.row;
      final startColumn = game.column;

      // 起點上方是牆。
      expect(game.move(-1, 0), isFalse);
      expect(game.row, startRow);
      expect(game.column, startColumn);

      // 右邊是路，可以走。
      expect(game.move(0, 1), isTrue);
      expect(game.column, startColumn + 1);
    });
  });

  group('小遊戲獎勵', () {
    test('抵達終點發獎勵，且重複遊玩遞減、不重複刷幣', () async {
      // 用純邏輯走到終點，確認 won 成立。
      final game = MazeGame(MazeMap(easyMazeGrid));
      const moves = <(int, int)>[
        (0, 1), (0, 1), (0, 1), (0, 1), // 向右到最右
        (1, 0), (1, 0), (1, 0), (1, 0), // 向下到最底
        (0, -1), // 向左踏入終點
      ];
      for (final move in moves) {
        game.move(move.$1, move.$2);
      }
      expect(game.won, isTrue);

      final progress = await ProfileProgressController.load(
        profileId: 'kid-games-reward',
        subscriptionManager: SubscriptionManager(),
      );

      // 第 1 次：完整獎勵。
      final first = await progress.grantMiniGameReward(
        gameId: mazeGameId,
        baseReward: mazeBaseReward,
      );
      // 第 2 次：半額。
      final second = await progress.grantMiniGameReward(
        gameId: mazeGameId,
        baseReward: mazeBaseReward,
      );
      // 第 3 次起：0（每日上限）。
      final third = await progress.grantMiniGameReward(
        gameId: mazeGameId,
        baseReward: mazeBaseReward,
      );

      expect(first, mazeBaseReward);
      expect(second, mazeBaseReward ~/ 2);
      expect(third, 0);
      expect(progress.coins, mazeBaseReward + (mazeBaseReward ~/ 2));

      // 唔影響每日挑戰計數。
      expect(progress.challengeParticipationCount, 0);
    });

    test('獎勵每日上限跨日自動重置', () async {
      var day = DateTime(2026, 12, 1, 10);
      final progress = await ProfileProgressController.load(
        profileId: 'kid-games-day',
        subscriptionManager: SubscriptionManager(),
        clock: () => day,
      );

      final first = await progress.grantMiniGameReward(
        gameId: findDiffGameId,
        baseReward: findDiffBaseReward,
      );
      final second = await progress.grantMiniGameReward(
        gameId: findDiffGameId,
        baseReward: findDiffBaseReward,
      );
      expect(first, findDiffBaseReward);
      expect(second, findDiffBaseReward ~/ 2);

      // 跨日後重置為完整獎勵。
      day = DateTime(2026, 12, 2, 9);
      final nextDay = await progress.grantMiniGameReward(
        gameId: findDiffGameId,
        baseReward: findDiffBaseReward,
      );
      expect(nextDay, findDiffBaseReward);
    });
  });
}
