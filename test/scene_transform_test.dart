import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/features/house/scene_transform.dart';

void main() {
  group('rotation', () {
    test('two-finger rotation works even when zoom is off', () {
      // 縮放開關關閉時，旋轉照樣可用。
      final rotation = SceneTransform.nextRotation(
        pointerCount: 2,
        startRotation: 0.0,
        gestureRotation: 0.75,
      );
      expect(rotation, closeTo(0.75, 1e-9));
    });

    test('single-finger drag keeps the original angle', () {
      final rotation = SceneTransform.nextRotation(
        pointerCount: 1,
        startRotation: 0.3,
        gestureRotation: 0.75,
      );
      expect(rotation, closeTo(0.3, 1e-9));
    });
  });

  group('scale', () {
    test('scale is unchanged when zoom is off', () {
      final scale = SceneTransform.nextScale(
        zoomEnabled: false,
        startScale: 1.0,
        gestureScale: 2.5,
      );
      expect(scale, 1.0);
    });

    test('scale clamps between 0.5x and 3x when zoom is on', () {
      expect(
        SceneTransform.nextScale(
          zoomEnabled: true,
          startScale: 1.0,
          gestureScale: 10.0,
        ),
        3.0,
      );
      expect(
        SceneTransform.nextScale(
          zoomEnabled: true,
          startScale: 1.0,
          gestureScale: 0.1,
        ),
        0.5,
      );
      expect(
        SceneTransform.nextScale(
          zoomEnabled: true,
          startScale: 2.0,
          gestureScale: 1.5,
        ),
        3.0,
      );
    });
  });
}
