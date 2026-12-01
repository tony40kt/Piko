/// 貼紙手勢數學：純函式，方便單元測試，也讓畫面程式碼保持簡潔。
///
/// 把「拖拽／旋轉／縮放」的數值計算抽離出來，只根據輸入回傳結果，
/// 不碰任何 Widget 或狀態，因此可以直接用 test 驗證：
/// - 縮放開關關閉時只能旋轉、不能縮放
/// - 縮放開啟時限制在 0.5x–3x
/// - 單指只移動，雙指才旋轉
class SceneTransform {
  SceneTransform._();

  /// 縮放的最小倍率（0.5x）。
  static const double minScale = 0.5;

  /// 縮放的最大倍率（3x）。
  static const double maxScale = 3.0;

  /// 計算下一幀的縮放倍率。
  ///
  /// - [zoomEnabled] 為 false 時維持原倍率（只准旋轉）。
  /// - [gestureScale] 是 GestureDetector 的累積縮放值，
  ///   搭配起始倍率 [startScale] 算出絕對倍率後再 clamp。
  static double nextScale({
    required bool zoomEnabled,
    required double startScale,
    required double gestureScale,
  }) {
    if (!zoomEnabled) return startScale;
    return (startScale * gestureScale).clamp(minScale, maxScale);
  }

  /// 計算下一幀的旋轉角度（弧度）。
  ///
  /// 只有雙指（[pointerCount] >= 2）才累加旋轉；
  /// 單指拖動時維持原角度，避免拖移時意外轉動。
  static double nextRotation({
    required int pointerCount,
    required double startRotation,
    required double gestureRotation,
  }) {
    if (pointerCount < 2) return startRotation;
    return startRotation + gestureRotation;
  }
}
