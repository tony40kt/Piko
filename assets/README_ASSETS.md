# 資產規範（Assets）

## 命名

| 前綴 | 用途 | 目錄 |
|---|---|---|
| `icon_` | 單一功能圖示（金幣、垃圾桶） | `assets/images/ui/svg/` |
| `btn_` | 按鈕底圖／狀態 | `assets/images/ui/svg/` |
| `panel_` | 面板底板 | `assets/images/ui/svg/` |
| `dpad` | 方向鍵 | `assets/images/ui/svg/` |
| `sticker_` | 可拖拽貼紙 | `assets/images/stickers/svg/` |
| `map_` | 地圖與區域烏雲 | `assets/images/map/` |
| `quiz_` | 題目配圖 | `assets/images/quiz/` |

檔名一律小寫 snake_case，不加版本號。

## 尺寸

- 圖示／貼紙：`viewBox 256x256`（正方形，等比縮放）
- 面板：`viewBox 320x120`
- 地圖：至少 2048x2048，PNG 或 SVG

## 風格（詳見 docs/ART_STYLE.md）

- 描邊：`#4A3728`，10px（256 畫布）
- 貼紙外加 22px 白色外框
- 色盤：`#FFD93D` `#FF6B6B` `#6BCB77` `#FFA45B` `#E0AE79` `#4FA05B` `#FFF8E7`
- 禁止漸層、陰影（地面接觸陰影除外）、文字

## SVG → PNG 匯出（Windows）

```powershell
$edge='C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
$html='C:\temp\wrap.html'
@"<html><body style='margin:0;background:#FFF8E7'><img src='file:///C:/path/to/asset.svg' width='256' height='256'></body></html>"@ | Set-Content $html -Encoding UTF8
& $edge --headless --disable-gpu --hide-scrollbars --window-size=256,256 --screenshot='C:\temp\out.png' "file:///C:/temp/wrap.html"
```

透明底匯出加 `--default-background-color=00000000`。

## 驗收清單

- [ ] 透明背景
- [ ] 線寬與色盤一致
- [ ] 256 範圍內無裁切
- [ ] 縮到 48px 仍可辨識
- [ ] 與同批資產並排無違和
