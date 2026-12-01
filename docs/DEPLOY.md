# 部署與上架（DEPLOY）

Bundle ID：`com.tony40kt.piko`（Android applicationId 與 iOS PRODUCT_BUNDLE_IDENTIFIER 已一致）

## Android

### 簽名
- Keystore：`android/app/upload-keystore.jks`（alias：`upload`）
- 密碼與路徑：`android/key.properties`（已加入 `.gitignore`，**不入版控**）
- **務必備份**：`upload-keystore.jks` + `android/key.properties` 兩份檔到密碼管理器／雲端保險箱。遺失就永遠無法更新同一個 App。
- `android/app/build.gradle.kts` 會自動讀 `key.properties`；檔案不存在時退回 debug 簽名（僅供本機測試）。

### 產出 bundle
```powershell
flutter build appbundle --release
# 產物：build/app/outputs/bundle/release/app-release.aab
```

### 上傳 Play Console
1. Play Console → 你的 App → 測試 → 內部測試
2. 建立新版本 → 上傳 `app-release.aab`
3. 填寫版本說明 → 儲存 → 審查 → 推出至內部測試

### CI（GitHub Actions）
`.github/workflows/flutter-build.yml` 的 Android job 需以下 secrets 才能簽名：
- `ANDROID_KEYSTORE_BASE64`：`base64 -w0 android/app/upload-keystore.jks`（Windows：`[Convert]::ToBase64String([IO.File]::ReadAllBytes('android/app/upload-keystore.jks'))`）
- `ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD`

## iOS（Codemagic）

1. Codemagic → Add application → 選 GitHub repo `tony40kt/Piko`
2. Teams → Integrations → App Store Connect → 加入 API Key（Issuer ID、Key ID、.p8），命名 **PikoAppStoreConnect**
3. 在 App Store Connect 建立 App（Bundle ID `com.tony40kt.piko`）
4. Codemagic 會讀 `codemagic.yaml` 的 `ios-release` workflow：建置 → 簽名 → 上傳 TestFlight
5. 首次需在 Codemagic 的 Code signing identities 讓它自動管理憑證（會呼叫 Apple API）

## RevenueCat
- 開戶後建立 Project → App（Android `com.tony40kt.piko`、iOS 同上）
- 把 Public SDK Key 填入設定（見 `lib/core/subscription/`），並建立 entitlement `premium`
- 產品 ID 建議：`piko_monthly`（HK$28/月）、`piko_yearly`（HK$198/年）

## 版本號
- `pubspec.yaml` 的 `version: 1.0.0+1` → `x.y.z+build`
- 每次上架 build 號必須遞增
