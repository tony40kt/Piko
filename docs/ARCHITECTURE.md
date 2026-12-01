# 架構說明（Piko / 奇妙貼貼島）

## 目錄結構

```
lib/
  main.dart                 應用入口，載入 profile 後決定首頁
  app.dart                  MaterialApp、路由、主題、l10n 綁定
  core/
    l10n/                   多語系（zh-TW / zh-CN / en），JSON 字典載入＋AppLocalizations
    progress/               profile_progress_controller：金幣、解鎖、已購貼紙、每日挑戰狀態
    subscription/           subscription_manager（RevenueCat 抽象）、paywall_controller、paywall_sheet
  features/
    profile/                建立／切換／編輯／刪除帳戶
    quiz/                   題庫載入、出題、獎勵結算
    daily_challenge/        每日挑戰限制與累積計數
    island/                 主地圖、區域解鎖、烏雲圖層
    house/                  場景編輯：貼紙拖拽／旋轉／縮放／存檔（scene_store、scene_transform、sticker_catalog）
    games/                  找不同、迷宮（獨立傳送門）
```

## 狀態管理

- 一律 ChangeNotifier + InheritedNotifier（`ProfileScope` 之類），不引入 Riverpod/Bloc。
- 控制器職責：`ProfileController`（帳戶）、`ProfileProgressController`（金幣／解鎖／貼紙）、`QuizController`（單場測驗）、`SceneStore`（場景貼紙擺位）、`SubscriptionManager`（訂閱狀態）。
- 畫面只讀狀態、只發命令，不直接寫 SharedPreferences。

## 資料流

```
ProfileController --建立/切換--> ProfileProgressController --提供--> Island / House / Quiz
QuizController --答題結算--> ProfileProgressController.addCoins()
ProfileProgressController --unlockZone()/purchaseSticker()--> 持久化
SceneStore --貼紙擺位--> shared_preferences（key: scene_<profileId>_<scene>）
SubscriptionManager --isPremium--> 功能閘門（M5）
```

## 本地儲存策略

- 一律 `shared_preferences`，key 以 profile id（base64Url 編碼）區分，避免多帳戶互撞。
- 金幣、解鎖區域、已購貼紙、每日挑戰紀錄全部跟 profile 走。
- 讀取時採「缺欄位→預設值」容錯，禁止因舊版存檔拋錯。

## 資產載入

- 全部走 `pubspec.yaml` 的 `assets/` 目錄宣告（json / images/ui / map / stickers / quiz / style / games）。
- SVG 為設計主檔，`assets/images/**/svg/`；PNG 為渲染輸出（預覽／必要時打包用）。
- 圖片以 `Image.asset` 載入，貼紙以 `Transform` 疊在 `Stack` 上。

## 測試策略

- 單元測試：經濟（扣幣、保底、冪等）、解鎖、商店、場景持久化、手勢數學。
- Widget 測試：啟動流程、帳戶切換、quiz 導航。
- 每次提交必須 `flutter analyze` 零問題、`flutter test` 全綠。
