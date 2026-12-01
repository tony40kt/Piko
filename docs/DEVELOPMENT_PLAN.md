# 《奇妙貼貼島 / Piko》完整應用開發計劃書

- 版本：v1.0（提案，待老闆批准）
- 日期：2026-11-30
- 提案人：大內總管-羊咩（調度者，不直接寫 code，負責拆解、分派、驗收）
- 執行單位：兵部（架構／Flutter 開發）、工部（UI／資產）、禮部（內容／題庫／翻譯）、戶部（定價／商店經濟）
- 批准後生效範圍：全程自主推進至 **80% 完成度**，之後交老闆實機驗收

---

## 1. 專案目標

做一隻 2–6 歲幼兒用的貼紙佈置＋知識問答 App（Flutter，Android + iOS 雙上架），核心循環：

> 答題賺學習幣 → 買貼紙／解鎖島嶼區域 → 佈置大屋 → 每日挑戰 → 訂閱解鎖更多

**商業模式**：免費下載 + RevenueCat 訂閱（免費版限制：多帳戶、區域 1–4、每日挑戰加倍、限定貼紙）。

**不做（v1 明確排除）**：帳號雲端同步、社交功能、排行榜、廣告、AI 生成題目、後台 CMS。

---

## 2. 現況審計（2026-11-30 實測）

| 項目 | 現況 | 判定 |
|---|---|---|
| 程式碼規模 | 16 個 Dart 檔、3,984 行 | 骨架已成形 |
| 已完成模組 | profile（多帳戶）、l10n（zh-TW/zh-CN/en）、quiz、island、house/scene、games、subscription/paywall、progress | 功能面約 **45%** |
| 測試 | startup_test、progress_test、home_quiz_navigation_test | 覆蓋率偏低，無 golden、無全流程 widget 測試 |
| 題庫 | questions_pool.json + question_pool_refer.json | 數量未達標（目標 ≥300 題） |
| 貼紙 | stickers.json + 3 張 SVG 試做 | 目標 40+，現有 3 |
| 場景圖 | map_base、4 張烏雲、house_interior、style_sheet | 有原型，需重繪至統一畫風 |
| 上架基建 | 無 CI、無 privacy policy、無商店素材、無 RevenueCat 實帳 | **0%** |
| 整體 | — | **約 45%** |

**結論**：架構階段（階段 1–2）大致完成；階段 3–5 是主要缺口；上架基建完全未動。距離 80% ≈ **6–8 週**（4 個部門並行）。

---

## 3. 「80% 完成度」的定義（可量化）

以下**全部**達成才算 80%，才交老闆驗收：

1. flutter analyze → 0 error / 0 warning
2. flutter test → 全綠；核心邏輯（獎勵經濟、每日挑戰、解鎖、權限）單元測試覆蓋 ≥ 70%
3. 主流程（建立帳戶→答題→賺幣→買貼紙→佈置）在 Android 實機／模擬器零崩潰跑通
4. 40 張貼紙、4 個區域、大屋室內、2 個小遊戲全部可玩（非佔位圖）
5. 三語（繁中／簡中／英文）文字 100% 覆蓋，無 hardcode 字串
6. RevenueCat sandbox 可完成訂閱／恢復購買，免費限制全部生效
7. flutter build appbundle + flutter build apk --release 成功產出
8. Play Console 內部測試軌道可安裝（iOS 見風險 R1）
9. 無殭屍碼、無未完成核心功能的 TODO
10. docs/ 有交接文件：架構圖、資產清單、部署步驟、測試清單

---

## 4. 架構決策（v1 定案）

- **框架**：Flutter（Dart 3），單一 codebase 出雙平台
- **狀態管理**：沿用現有 ChangeNotifier + InheritedNotifier，不引入 Riverpod/Bloc（避免重寫）；單檔超過 600 行才局部重構
- **本地儲存**：shared_preferences（v1 不上雲端，多帳戶以 profile id 分 key）
- **訂閱**：purchases_flutter（RevenueCat），單一 entitlement premium
- **國際化**：flutter_localizations + JSON 字典（assets/json/i18n/），禁止 hardcode
- **渲染**：貼紙場景用 Stack + Transform（旋轉／縮放），不用 game engine
- **資產**：圖示／貼紙 → SVG 手繪（統一線寬、#4A3728 描邊）；全幅場景 → 本地 SDXL Turbo ＋修圖
- **CI**：GitHub Actions（analyze / test / build apk+aab）；iOS 走 GitHub macOS runner 或 Codemagic

---

## 5. 工作分解與里程碑（M0–M8）

> 每個里程碑有交付物、驗收標準、負責部門。上一關未過不開下一關。

### M0 基建與基線（3 天）
- 交付：analyze/test 基線報告、CI workflow、分支保護、docs/PLAN_TRACKER.md
- 驗收：CI 綠燈、main 不可直推
- 負責：兵部

### M1 資產生產線（1.5 週，與 M2 並行）
- 交付：UI 元件 15 件、貼紙 40 張（SVG 主檔 + PNG 匯出）、4 區域烏雲、地圖底圖重繪、大屋剖面
- 驗收：風格 100% 一致（線寬、色盤、描邊）、透明底、命名符合 assets/README_ASSETS.md
- 負責：工部（我逐張目視驗收，不合格重做）

### M2 題庫與獎勵經濟（1 週）
- 交付：≥300 題（2–6 歲分級）、獎勵演算法（完美 15／錯一次 −2／保底 5／難度加成／ceil）、每日挑戰（每日一次、答對 3 分）
- 驗收：README_progress 階段 2 全部測試項通過 ＋ 單元測試
- 負責：禮部（內容）＋兵部（邏輯）

### M3 貼紙拖拽與場景編輯（1.5 週）★核心體驗
- 交付：拖拽、雙指旋轉、可選縮放、垃圾桶刪除確認、最近使用 10 個、分類分頁、佈置存檔
- 驗收：20 張貼紙同屏 60fps、無穿模、重開 App 佈置完整還原
- 負責：兵部

### M4 島嶼解鎖與經濟閉環（1 週）
- 交付：4 區域金幣解鎖、烏雲消失動畫、狀態持久化、貼紙商店
- 驗收：解鎖後重啟仍解鎖；金幣不為負；存檔兼容舊版
- 負責：兵部

### M5 訂閱與權限閘門（1 週）
- 交付：RevenueCat 串接、isPremium 全功能閘門、付費牆 UI、恢復購買、sandbox 測試
- 驗收：免費版 5 項限制全部生效；sandbox 購買即時解鎖；恢復購買成功
- 負責：兵部 ＋戶部（定價／文案）

### M6 小遊戲（1 週）
- 交付：找不同（2–3 歲 3 點、4–6 歲 5 點）、2D 迷宮＋D-Pad、難度過濾
- 驗收：座標零偏移、迷宮不穿牆、不影響每日挑戰計數
- 負責：兵部 ＋工部（關卡圖）

### M7 品質硬化（1 週）
- 交付：widget／golden 測試、a11y（字級、對比）、啟動效能、記憶體檢查、錯誤 log
- 驗收：§3 全部量化門檻達標
- 負責：兵部

### M8 上架準備與內部測試（1 週）
- 交付：app icon／splash／商店截圖與文案、privacy policy、Data safety 表、Play 內部測試軌、版本策略、docs/DEPLOY.md
- 驗收：內部測試連結可安裝、商店後台資料填妥（提交由老闆按鈕）
- 負責：兵部 ＋工部 ＋戶部

**總計約 8 週**：2026-12-01 起 → 2027-01 底達 80%，農曆年前可驗收。

---

## 6. 執行與監督機制

- **每日**：我檢查 docs/PLAN_TRACKER.md，落後即重新分派，不問老闆
- **每 3 日**：跑 analyze + test + 一輪關鍵流程，結果寫入 tracker
- **每週**：≤10 行進度摘要（完成／進行中／風險），只在有實質變化時發
- **升級規則（只有這 4 種情況找你）**：
  1. 需要你付款或開帳戶（Apple、Google、RevenueCat）
  2. 需要你的實機／帳號授權才能驗證
  3. 兩條技術路線都失敗，需要你選方向
  4. 內容／風格需要你拍板（例如角色定案圖）
- **我可自行決定**：技術選型、套件、重構、資產重做、排程調整、安裝 skill／工具、開分支與 PR

---

## 7. 風險登記

| 編號 | 風險 | 影響 | 對策 |
|---|---|---|---|
| R1 | 冇 Mac，iOS 無法本機打包 | 上架延遲 | GitHub macOS runner／Codemagic 雲端打包；需 Apple Developer（USD 99/年） |
| R2 | Apple 兒童類審查嚴格（13 歲以下無外鏈、無廣告、無追蹤） | 被拒 | 兒童類合規清單、家長閘門 |
| R3 | RevenueCat／商店帳戶未開 | 阻塞 M5 | 老闆開戶（見 §8） |
| R4 | Copilot credits 每月 1500 上限 | 進度放緩 | 本地模型頂替、任務合併 |
| R5 | 美術品質不統一 | 體驗差 | SVG-first 生產線 ＋ 我逐張驗收 |
| R6 | 題目與年齡不匹配 | 家長負評 | 禮部分級 ＋ 老闆抽查樣本 |

---

## 8. 需要老闆一次性決定的事項（不逐件問）

1. **批准本計劃** → 即刻開工
2. Apple Developer 帳戶（USD 99/年）—— 現有帳戶？何時可開？
3. Google Play 開發者帳戶（USD 25 一次）
4. RevenueCat 帳戶（免費 tier 夠用）
5. 訂閱定價意向（建議月費 HK$28／年費 HK$198）
6. App 顯示名稱與開發者名稱（建議「奇妙貼貼島 / Piko」、「Tony Cheung」）
7. 角色定案：Piko 兔子是否沿用現有 style_sheet 版本？

以上 2–7 可分批答，不阻塞 M0–M4，只影響 M5／M8。

---

## 9. 批准方式

回覆「**批准**」即生效；有修改就講要改邊一條，我更新版本再開工。
