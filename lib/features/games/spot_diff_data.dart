/// 找不同小遊戲的純資料結構與命中判定邏輯。
///
/// 全部內容都是「純資料 + 純函式」，唔依賴 Flutter widget，
/// 方便在單元測試直接驗證，也唔需要讀取 JSON 資產。
library;

/// 單一差異點的正規化座標（0..1）。
///
/// 用正規化座標（相對於整張圖的寬高比例）代表差異位置，
/// 咁樣無論畫面實際像素幾大，同一組資料都可以直接套用。
class DiffPoint {
  const DiffPoint({required this.x, required this.y});

  /// 水平位置（0 = 最左、1 = 最右）。
  final double x;

  /// 垂直位置（0 = 最上、1 = 最下）。
  final double y;
}

/// 找不同關卡資料。
///
/// [original] 與 [compare] 用同一組 emoji 網格表示兩張「圖」，
/// [differences] 記錄對照圖上與原圖不同的格子中心座標。
class SpotDiffLevel {
  const SpotDiffLevel({
    required this.columns,
    required this.original,
    required this.compare,
    required this.differences,
  });

  /// 每列格數。
  final int columns;

  /// 原圖（參考圖）。
  final List<String> original;

  /// 對照圖（含差異，由小朋友點擊找出）。
  final List<String> compare;

  /// 全部差異點（依「依年齡過濾」的順序排列，數量至少 5 個）。
  final List<DiffPoint> differences;

  /// 總列數（由格子數量與列數推算）。
  int get rows => (original.length / columns).ceil();

  /// 總格子數。
  int get cellCount => original.length;

  /// 依年齡決定要找的差異點數量：
  /// 2–3 歲 3 個、4–6 歲 5 個。
  static int diffCountForAge(int age) => age <= 3 ? 3 : 5;

  /// 依年齡回傳本次要尋找的差異點（直接取前 N 個）。
  List<DiffPoint> activeDifferences(int age) =>
      differences.take(diffCountForAge(age)).toList();

  /// 將差異點座標換算成格子索引（用於在對照圖上標記已找到的格子）。
  int cellIndexAt(DiffPoint point) {
    final column =
        (point.x * columns).floor().clamp(0, columns - 1).toInt();
    final row = (point.y * rows).floor().clamp(0, rows - 1).toInt();
    return (row * columns) + column;
  }
}

/// 點擊命中判定（純函式）。
///
/// 給定點擊正規化座標、命中半徑與目標差異點清單，
/// 回傳命中的差異點索引；未命中回傳 -1。
/// 使用平方距離比較，避免開根號。
int hitDifferenceIndex({
  required double tapX,
  required double tapY,
  required double radius,
  required List<DiffPoint> targets,
}) {
  for (var i = 0; i < targets.length; i++) {
    final dx = targets[i].x - tapX;
    final dy = targets[i].y - tapY;
    if ((dx * dx) + (dy * dy) <= radius * radius) return i;
  }
  return -1;
}

/// 內建找不同關卡（4 列 × 3 行，共 5 個差異點）。
///
/// 差異點順序即「年齡過濾」的優先順序：
/// 2–3 歲取前 3 個、4–6 歲取全部 5 個。
const SpotDiffLevel spotDiffLevel = SpotDiffLevel(
  columns: 4,
  original: [
    '🐶', '🐱', '🍎', '⭐',
    '🌴', '🦀', '🌈', '🎈',
    '🐟', '🌸', '🍦', '🚗',
  ],
  compare: [
    '🐶', '🐰', '🍎', '⭐',
    '🌵', '🦀', '🌈', '🎁',
    '🐟', '🌺', '🍦', '✈️',
  ],
  differences: [
    // 格子 1（第 1 列第 2 格）：🐱 → 🐰
    DiffPoint(x: 0.375, y: 0.16666666666666666),
    // 格子 4（第 2 列第 1 格）：🌴 → 🌵
    DiffPoint(x: 0.125, y: 0.5),
    // 格子 7（第 2 列第 4 格）：🎈 → 🎁
    DiffPoint(x: 0.875, y: 0.5),
    // 格子 9（第 3 列第 2 格）：🌸 → 🌺
    DiffPoint(x: 0.375, y: 0.8333333333333334),
    // 格子 11（第 3 列第 4 格）：🚗 → ✈️
    DiffPoint(x: 0.875, y: 0.8333333333333334),
  ],
);
