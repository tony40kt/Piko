/// 小遊戲獎勵規則與關卡識別碼（純資料 + 純函式）。
library;

/// 找不同的每日基礎獎勵（介於 5–10 枚學習幣）。
const int findDiffBaseReward = 8;

/// 迷宮的每日基礎獎勵（介於 5–10 枚學習幣）。
const int mazeBaseReward = 6;

/// 找不同關卡 ID（供每日獎勵追蹤使用）。
const String findDiffGameId = 'find_diff';

/// 迷宮關卡 ID（供每日獎勵追蹤使用）。
const String mazeGameId = 'maze';

/// 依當日過關次數計算本次應發放的獎勵（每日遞減，避免刷幣）。
///
/// - 第 1 次過關：完整 [baseReward]
/// - 第 2 次過關：半額（無條件捨去）
/// - 第 3 次起：0（每日上限）
int miniGameRewardForPlay({
  required int baseReward,
  required int playNumber,
}) {
  if (playNumber <= 0 || baseReward <= 0) return 0;
  if (playNumber == 1) return baseReward;
  if (playNumber == 2) return baseReward ~/ 2;
  return 0;
}
