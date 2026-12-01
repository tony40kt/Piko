# 《奇妙貼貼島》美術風格規格

所有 AI 生成或外包美術都必須跟隨本文件，確保整座島風格一致。

## 現行風格：柔和繪本水彩（Soft Storybook Watercolour）

經本地 SDXL Turbo 實測，呢個風格最穩定，亦適合 2-6 歲。

```
soft watercolour storybook illustration, thick dark brown outline,
warm pastel palette, cute rounded shapes, gentle friendly mood, no text
```

物件類追加：`single subject in the centre, plain white background, nothing else`
負面詞：`pattern, repeating, seamless, wallpaper, grid, collage, multiple objects,
cluttered background, shadow, ground, floor, text, watermark, photo, 3d render`

## 生成參數（已實測）

| 項目 | 值 |
|---|---|
| Checkpoint | `sd_xl_turbo_1.0_fp16.safetensors` |
| Steps | 6 |
| CFG | 1.8 |
| Sampler | dpmpp_2m / karras |
| 尺寸 | 場景 1152x768；物件 768x768 |

## 色盤

| 用途 | 色碼 |
|---|---|
| 珊瑚紅（主按鈕／錯誤） | `#FF6B6B` |
| 蜜桃橙（次要按鈕） | `#FFA45B` |
| 陽光黃（學習幣／高亮） | `#FFD93D` |
| 薄荷綠（成功／小遊戲） | `#6BCB77` |
| 天空藍（每日挑戰／水域） | `#4D96FF` |
| 薰衣草紫（夢幻雲天） | `#B197FC` |
| 奶油白（背景） | `#FFF8E7` |
| 深棕（描邊／文字） | `#4A3728` |

## 規則

1. 所有物件用 `#4A3728` 粗描邊，線寬一致。
2. 光源統一左上，柔和陰影。
3. 角色 Q 版圓潤，眼神溫和，嚴禁恐怖元素。
4. 貼紙類需去背（`scripts/art/make_alpha.ps1`）。
5. 禁止：文字、水印、金屬漸層、寫實材質、重複圖案拼貼。

## 已知限制

本地 checkpoint 對「單一主體」嘅遵從度唔穩定，物件類 prompt 有時會生成
拼貼／重複圖案。遇到時調低主體複雜度、換 seed 重試，或改用外包美術。

## 工具

```powershell
# 生成全部資產（可加 -Only <name> 單獨生成）
powershell -File scripts/art/generate_art.ps1

# 去背（只適用於單一物件圖）
powershell -File scripts/art/make_alpha.ps1 -Path assets/images/stickers/xxx.png
```

## 風格基準

`assets/images/style/style_sheet.png`（原圖）
`assets/images/style/style_sample_alpha.png`（去背後示範）
