import 'subscription_manager.dart';

/// 訂閱權限閘門（M5）。
///
/// 這是「唯一」的免費／Premium 判斷中心，避免五個功能畫面各自複製
/// 相同的 isPremium 條件。所有需要訂閱才能使用的功能，都應改由
/// 這裡的具名方法做判斷，畫面只負責「顯示付費牆」與「執行後續動作」。
///
/// 測試時可透過 SubscriptionManager.debugSetPremium 注入假的
/// Premium 狀態，讓單元測試同時驗證免費版與訂閱版兩種情況。
class PremiumGate {
  PremiumGate(this._subscriptionManager);

  final SubscriptionManager _subscriptionManager;

  /// 目前是否為訂閱用戶（唯讀）。單一來源就是
  /// SubscriptionManager.isPremium。
  bool get isPremium => _subscriptionManager.isPremium;

  /// 限制 1：是否可新增下一個兒童帳戶。
  ///
  /// 免費版最多 1 個帳戶，因此只有「目前 0 個」或「已訂閱」
  /// 才允許建立新帳戶。
  bool canAddAdditionalProfile(int existingCount) =>
      isPremium || existingCount < 1;

  /// 限制 2：是否可解鎖島嶼區域（區域 0 永久免費，1~4 為 Premium）。
  ///
  /// 免費版不可解鎖任何付費區域；此方法不檢查金幣餘額，
  /// 餘額判斷仍由 ProfileProgressController.unlockZone 負責。
  bool canUnlockZone() => isPremium;

  /// 限制 3：是否可再次開始每日挑戰。
  ///
  /// 免費版每日限 1 次，因此「今日已開始過」時只有訂閱用戶可再挑戰。
  bool canStartDailyChallengeAgain(bool alreadyStartedToday) =>
      isPremium || !alreadyStartedToday;

  /// 限制 4：每日挑戰的單題獎勵（訂閱用戶雙倍）。
  ///
  /// 免費版無雙倍，直接回傳 baseCoins；訂閱用戶回傳兩倍。
  int dailyChallengeReward(int baseCoins) => isPremium ? baseCoins * 2 : baseCoins;

  /// 限制 5：是否可領取累積限定貼紙。
  ///
  /// 必須「已達累積里程碑」且「已訂閱」才能領取；免費版僅顯示鎖定。
  bool canClaimMilestoneSticker(bool reachedMilestone) =>
      isPremium && reachedMilestone;
}
