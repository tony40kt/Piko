import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/features/house/scene_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('placement persistence', () {
    test('position, scale and rotation persist after release', () async {
      final store = await SceneStore.load(profileId: 'kid-1', sceneId: 'house');
      final placed = await store.addSticker('sofa');

      // 模擬拖拽放開後寫入的位置／旋轉／縮放。
      await store.updatePlacement(
        0,
        placed.copyWith(dx: 0.42, dy: 0.66, scale: 1.5, rotation: 0.8),
      );

      final reloaded =
          await SceneStore.load(profileId: 'kid-1', sceneId: 'house');
      expect(reloaded.placed, hasLength(1));

      final restored = reloaded.placed.single;
      expect(restored.stickerId, 'sofa');
      expect(restored.dx, closeTo(0.42, 1e-9));
      expect(restored.dy, closeTo(0.66, 1e-9));
      expect(restored.scale, closeTo(1.5, 1e-9));
      expect(restored.rotation, closeTo(0.8, 1e-9));
    });

    test('placement is isolated per profile and per scene', () async {
      await (await SceneStore.load(profileId: 'kid-1', sceneId: 'house'))
          .addSticker('dog');

      expect(
        (await SceneStore.load(profileId: 'kid-1', sceneId: 'house')).placed,
        hasLength(1),
      );
      expect(
        (await SceneStore.load(profileId: 'kid-2', sceneId: 'house')).placed,
        isEmpty,
      );
      expect(
        (await SceneStore.load(profileId: 'kid-1', sceneId: 'island')).placed,
        isEmpty,
      );
    });
  });

  group('recent list', () {
    test('dedupes, orders by time, and caps at 10', () async {
      final store =
          await SceneStore.load(profileId: 'kid-1', sceneId: 'house');

      // 依序加入 11 個貼紙，最後再重複貼 'a'。
      for (final id in ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'a']) {
        await store.addSticker(id);
      }

      expect(store.recentIds.length, 10);
      // 最近一次使用排在最前面。
      expect(store.recentIds.first, 'a');
      // 'a' 去重後只出現一次。
      expect(store.recentIds.where((id) => id == 'a').length, 1);
      // 排序：最新到最舊，最早加入的 'b' 被擠出前 10。
      expect(store.recentIds, ['a', 'k', 'j', 'i', 'h', 'g', 'f', 'e', 'd', 'c']);
    });

    test('recent list persists across reload', () async {
      final store =
          await SceneStore.load(profileId: 'kid-1', sceneId: 'house');
      await store.addSticker('rainbow');
      await store.addSticker('crab');

      final reloaded =
          await SceneStore.load(profileId: 'kid-1', sceneId: 'house');
      expect(reloaded.recentIds, ['crab', 'rainbow']);
    });
  });
}
