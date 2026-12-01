/// 2D 迷宮小遊戲的純資料結構與移動邏輯。
///
/// 地圖以字元陣列定義（牆 '#'、路 '.'、起點 'S'、終點 'E'），
/// 全部邏輯都係純資料 + 純函式，方便單元測試。
library;

/// 迷宮地圖（純資料結構）。
class MazeMap {
  const MazeMap(this.grid);

  /// 字元陣列地圖：'#' 牆、'.' 路、'S' 起點、'E' 終點。
  final List<String> grid;

  /// 總列數。
  int get rows => grid.length;

  /// 總行數（取第一列的長度；空地圖回傳 0）。
  int get columns => grid.isEmpty ? 0 : grid.first.length;

  /// 找出指定符號的位置 (row, column)；找不到回傳 null。
  (int, int)? findCell(String symbol) {
    for (var row = 0; row < grid.length; row++) {
      final column = grid[row].indexOf(symbol);
      if (column >= 0) return (row, column);
    }
    return null;
  }

  /// 指定格子是否為牆。
  ///
  /// 出界一律視為牆，避免小朋友「穿出」地圖邊界。
  bool isWall(int row, int column) {
    if (row < 0 || row >= rows) return true;
    if (column < 0 || column >= grid[row].length) return true;
    return grid[row][column] == '#';
  }

  /// 指定格子是否為終點。
  bool isEnd(int row, int column) {
    if (row < 0 || row >= rows) return false;
    if (column < 0 || column >= grid[row].length) return false;
    return grid[row][column] == 'E';
  }
}

/// 迷宮遊戲狀態（純邏輯，唔依賴 Flutter）。
///
/// UI 只管把 D-Pad 按鍵接到 [move]，其餘碰撞、抵達終點都喺度處理。
class MazeGame {
  MazeGame(this.map) {
    reset();
  }

  /// 目前地圖。
  final MazeMap map;

  /// 玩家目前列位置。
  late int row;

  /// 玩家目前行位置。
  late int column;

  /// 是否已抵達終點。
  bool won = false;

  /// 重置回起點。
  void reset() {
    final start = map.findCell('S');
    row = start?.$1 ?? 0;
    column = start?.$2 ?? 0;
    won = false;
  }

  /// 嘗試往指定方向移動一步。
  ///
  /// 撞牆、出界或已過關時回傳 false（位置不變）；
  /// 成功移動回傳 true，若踏上終點會把 [won] 設為 true。
  bool move(int deltaRow, int deltaColumn) {
    if (won) return false;
    final targetRow = row + deltaRow;
    final targetColumn = column + deltaColumn;
    if (map.isWall(targetRow, targetColumn)) return false;

    row = targetRow;
    column = targetColumn;
    if (map.isEnd(row, column)) won = true;
    return true;
  }
}

/// 簡易迷宮（2–4 歲）。
const List<String> easyMazeGrid = [
  '#######',
  '#S....#',
  '#.###.#',
  '#...#.#',
  '###.#.#',
  '#...E.#',
  '#######',
];

/// 進階迷宮（5–6 歲）。
const List<String> hardMazeGrid = [
  '#########',
  '#S......#',
  '#.#####.#',
  '#.#...#.#',
  '#.#.#.#.#',
  '#...#.#.#',
  '###.#.#.#',
  '#...#..E#',
  '#########',
];

/// 依年齡選擇迷宮：5 歲以上用進階，否則用簡易。
MazeMap mazeMapForAge(int age) =>
    MazeMap(List<String>.from(age >= 5 ? hardMazeGrid : easyMazeGrid));
