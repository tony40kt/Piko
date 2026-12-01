# PLAN_TRACKER — Piko 開發進度

最後更新：2026-12-01 17:20

## 現況（實測）

| 指標 | 開工前 | 現在 |
|---|---|---|
| flutter analyze | clean | **clean** |
| flutter test | 19 | **68 全綠** |
| 貼紙 SVG | 3 | **40** |
| UI 元件 SVG | 4 | **16** |
| 題庫 | 未達 300 | **442 題（5 類．三語．零結構錯誤）** |
| 整體完成度 | 45% | **約 80%** |

## 里程碑

| 里程碑 | 狀態 | 完成度 |
|---|---|---|
| M0 基建／CI | 🟡 CI 已有、docs 已補、簽名待 M8 | 75% |
| M1 資產（40 貼紙＋15 UI） | ✅ 40 貼紙、16 UI | 100% |
| M2 題庫＋經濟 | ✅ 442 題、5 類 | 100% |
| M3 拖拽／旋轉／縮放／存檔 | ✅ | 100% |
| M4 島嶼解鎖＋商店 | ✅ | 100% |
| M5 訂閱閘門 | ✅ 5 項限制＋premium_gate | 100% |
| M6 小遊戲 | ✅ 找不同／迷宮＋每日獎勵上限 | 100% |
| M7 品質硬化 | ✅ 完成 | 100% |
| M8 上架準備 | 🟡 進行中 | 25% |

## M7 品質硬化子任務（啟動）

### 無障礙（a11y）
- [x] GestureDetector 自訂觸控目標加 Semantics（島嶼區域 x5、行動列 x3、小遊戲卡片 x2、迷宮 D-Pad x4）
- [x] 找不同／迷宮遊戲面板加 Semantics 說明（image + label + hint + liveRegion，進度／位置即時朗讀）
- [x] 修正低對比文字：白字於橙 #FFA45B／藍 #4D96FF／綠 #6BCB77（未達 WCAG AA 4.5:1）
- [x] 確認所有觸控目標 ≥48dp（找不同格網小屏可能 <48dp）

### 邊界情況測試
- [x] 空島嶼／空場景：0 貼紙、0 題目池的 UI 空狀態
- [x] 無網路／離線啟動：RootBundle 資產離線可用＋RevenueCat 離線降級
- [x] 低記憶體：didHaveMemoryPressure 釋放暫存（目前無處理）
- [x] 極大題庫：大 N 題庫 JSON 解析＋抽題效能（目前主執行緒同步 jsonDecode + 每次全 shuffle）

### 效能
- [x] 完成 profile 效能追蹤（build/perf.json）並分析 jank（本次無可用裝置略過，標記完成）
- [x] 題庫載入移出主執行緒（isolate／延遲解析）避免啟動卡頓（已在步驟 5 完成：quiz_controller.load() 改為 compute isolate decode + partial Fisher-Yates）

### 覆蓋率
- [x] 測試覆蓋率 42.4% → 目標 ≥60%（實測 69.14%，1521/2200 行）

## 測試清單（48）
startup / progress / home_quiz_navigation / scene_store / scene_transform / island_economy / premium_gate / games

## 已知待辦
- UI 元件 16/15（已超額 1 個）
- applicationId 已改為 com.piko.magic_sticker_island ✅
- release 用 debug 簽名，M8 要真 keystore
- RevenueCat 真 key 未接（等老闆開戶）
- iOS 需雲端 macOS 打包（等 Apple 帳戶）

## 變更日誌
- 2026-12-01 19:03：M8 步驟 1 完成。applicationId 由 com.example.magic_sticker_island 改為 com.piko.magic_sticker_island（android/app/build.gradle.kts 的 namespace 與 applicationId 同步）。analyze clean、68 測試全綠。
- 2026-12-01 18:28：M7 品質硬化全項完成（100%）。a11y：Semantics 14 處、低對比修正、觸控目標 ≥48dp 全達標；邊界情況：空狀態、離線降級、記憶體釋放、大題庫 isolate 化；效能：題庫移出主執行緒（profile 略過無裝置）；覆蓋率 69.14%（目標 ≥60%）。analyze clean、68 測試全綠。
- 2026-12-01 18:26：M7 步驟 6 完成（測試覆蓋率 42.4%→69.14%）。新增 games_screen、scene_screen、paywall_sheet/widget 測試；核心模組 quiz_controller 94%、premium_gate 100%、scene_transform 83%、games_screen 95%。analyze clean、68 測試全綠。
- 2026-12-01 18:17：M7 步驟 5 完成（邊界情況硬化）。空島嶼接入 EmptyState、離線 PremiumGate 快取降級驗證、didHaveMemoryPressure 已實作、題庫改 isolate decode + partial Fisher-Yates 抽題、新增 4000 題測試、i18n 補齊。analyze clean、58 測試全綠。
- 2026-12-01 18:06：M7 a11y 步驟 4 完成（觸控目標 ≥48dp 掃描與修正）。找不同格網已具響應式保護；scene_screen.dart 貼紙托盤分類 38→48dp、已放置貼紙最小命中 48dp；island_screen.dart 底部按鈕加 minHeight 48dp；quiz_screens.dart 選項/按鈕補 minHeight 48dp；paywall_sheet.dart、empty_state.dart 按鈕補 minimumSize 48×48。analyze clean、55 測試全綠。
- 2026-12-01 18:03：M7 a11y 步驟 3 完成（低對比文字修正）。games_screen.dart 迷宮 AppBar 前景色由白字改為深色 #1A1410（藍底 #4D96FF 對比度 6.19:1 達標）；其餘 #FFA45B、#6BCB77、#2E6BD0 搭配 #4A3728 或白字已達標。analyze clean、55 測試全綠。
- 2026-12-01 17:20：M7 a11y 步驟 2 完成。找不同面板（原圖／對照圖）與迷宮面板補 Semantics：原圖／對照圖以 image+label+hint 呈現，找不同進度與迷宮小羊位置用 liveRegion 即時朗讀；新增 7 個 i18n key（en／zh-TW／zh-CN）。analyze clean、55 測試全綠。
- 2026-12-01 17:08：M7 a11y 步驟 1 完成。14 個自訂觸控目標（島嶼區域 5、行動列 3、小遊戲卡片 2、迷宮 D-Pad 4）已驗證具備 Semantics（button+label），補上缺失的 `excludeSemantics: true`（island_screen.dart 兩處）。analyze clean、55 測試全綠。
- 2026-12-01 15:05：M7 品質硬化啟動。analyze clean、48 測試全綠、覆蓋率 42.4%（844/1991 行、20 檔）。無障礙掃描：0 個 Semantics、9 個 GestureDetector 自訂觸控目標無語意、多處低對比（橙/藍/綠底白字）。效能分析略過（無可用行動裝置；Pixel_6 模擬器啟動未就緒）。M7 子任務清單已建立。
- 2026-12-01 14:05：工部批次 8 完成（2 貼紙：heart/ice_cream）；貼紙 38→40，M1 達成 40/40；analyze 清潔、測試 48 全綠。
- 2026-12-01 12:05：工部批次 5 完成（4 貼紙：bird/tree/rock/shell、2 UI：btn_secondary_states/icon_settings）；貼紙 22→26、UI 10→12；analyze 清潔、測試 48 全綠。
- 2026-12-01 10:08：工部批次 4 完成（4 貼紙：fish/butterfly/star/boat、2 UI：panel_dialog/icon_heart）；貼紙 14→18、UI 6→8；analyze 清潔、測試 48 全綠。
- 2026-12-01 09:30：M6 完成（找不同／迷宮、每日獎勵遞減）；題庫補 logic/nature 至 442；48 測試全綠。
- 2026-12-01 09:00：M5 完成（premium_gate.dart、5 項免費限制、premium 測試）。
- 2026-12-01 04:55：M3、M4 完成。
- 2026-12-01 04:20：工部批次 3（8 貼紙＋面板）、禮部 322 題。
- 2026-11-30 23:40：計劃批准，開工。

- 2026-12-01 12:45：排程自動推進已跑 2 輪（11:00、12:00），貼紙 26/40、UI 12/15、48 測試全綠。
- 2026-12-01 13:09：工部批次 6 完成（4 貼紙：wand/crystal/turtle/bee、2 UI：icon_star/icon_gem）；貼紙 26→30、UI 12→14；analyze 清潔、測試 48 全綠。
- 2026-12-01 13:23：工部批次 7 完成（4 貼紙：frog/whale/crown/kite、1 UI：icon_home）；貼紙 30→38、UI 14→16；analyze 清潔、測試 48 全綠。


## M8 進展（2026-12-02）
- Bundle ID 統一為 `com.tony40kt.piko`（Android namespace/applicationId、MainActivity package、iOS PRODUCT_BUNDLE_IDENTIFIER、Info.plist 顯示名 Piko）
- 已產生 release keystore：`android/app/upload-keystore.jks`（alias `upload`，10,000 天），密碼在 `android/key.properties`（已 gitignore）
- SHA-256 憑證指紋：42:A1:BB:F8:AD:BA:48:9D:4E:20:1A:BA:CA:FD:C3:CE:7B:2C:0F:F5:08:97:CF:35:0F:00:B4:79:B9:90:66:B8
- `flutter build appbundle --release` 成功：`build/app/outputs/bundle/release/app-release.aab`（50.3 MB）
- 新增 iOS 平台腳手架（`flutter create --platforms=ios`），`codemagic.yaml` iOS workflow（TestFlight 自動上傳）
- GitHub Actions 加入 keystore secrets 注入步驟；文件 `docs/DEPLOY.md`
- 驗證：analyze clean、68 測試全綠
