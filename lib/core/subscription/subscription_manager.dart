import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'premium_gate.dart';

/// 管理 RevenueCat 訂閱狀態，供整個應用程式共用。
///
/// API 金鑰應由應用程式啟動設定或安全的建置設定傳入，不要寫入原始碼。
class SubscriptionManager extends ChangeNotifier {
  SubscriptionManager({
    this.premiumEntitlementId = 'premium',
    SharedPreferences? preferences,
  }) : _preferences = preferences;

  /// 上次已知訂閱狀態的快取鍵。
  static const String premiumCacheKey = 'subscription_premium_cache_v1';

  final String premiumEntitlementId;

  SharedPreferences? _preferences;

  bool _isPremium = false;
  bool _isLoading = false;
  bool _isInitialized = false;
  bool _isOffline = false;
  bool _revenueCatConfigured = false;
  bool _listenerRegistered = false;
  String? _configuredApiKey;
  Object? _lastError;
  Future<void>? _initializationFuture;

  bool get isPremium => _isPremium;

  /// 是否因離線而無法與 RevenueCat 通訊。
  bool get isOffline => _isOffline;

  /// 集中式權限閘門（M5）：所有需要 Premium 的功能都改由這裡判斷。
  PremiumGate get gate => PremiumGate(this);

  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  Object? get lastError => _lastError;

  /// 設定 RevenueCat 並載入目前使用者的權益。
  ///
  /// 重複呼叫會共用同一個初始化工作；若已使用不同的 API 金鑰設定，
  /// 則明確失敗，避免靜默連到錯誤的商店專案。
  Future<void> initialize({required String apiKey}) async {
    final normalizedApiKey = apiKey.trim();
    if (normalizedApiKey.isEmpty) {
      throw ArgumentError.value(apiKey, 'apiKey', 'API 金鑰不可為空');
    }
    if (_configuredApiKey != null &&
        _configuredApiKey != normalizedApiKey) {
      throw StateError('RevenueCat 已使用不同的 API 金鑰設定');
    }
    if (_isInitialized) return;
    final existingInitialization = _initializationFuture;
    if (existingInitialization != null) {
      await existingInitialization;
      return;
    }

    _configuredApiKey = normalizedApiKey;
    // 離線啟動時先套用上次已知的訂閱狀態，避免已知 Premium 用戶被誤判為免費。
    await restoreCachedPremium();
    final initialization = _configureAndLoad(normalizedApiKey);
    _initializationFuture = initialization;
    try {
      await initialization;
    } finally {
      if (!_isInitialized) {
        _initializationFuture = null;
      }
    }
  }

  Future<void> _configureAndLoad(String apiKey) async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      if (!_revenueCatConfigured) {
        await Purchases.configure(PurchasesConfiguration(apiKey));
        _revenueCatConfigured = true;
      }
      if (!_listenerRegistered) {
        Purchases.addCustomerInfoUpdateListener(_handleCustomerInfoUpdate);
        _listenerRegistered = true;
      }
      _applyCustomerInfo(await Purchases.getCustomerInfo());
      _isInitialized = true;
    } catch (error) {
      _lastError = error;
      if (isOfflineError(error)) _isOffline = true;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _handleCustomerInfoUpdate(CustomerInfo customerInfo) {
    _applyCustomerInfo(customerInfo);
  }

  void _applyCustomerInfo(CustomerInfo customerInfo) {
    final updatedPremiumStatus =
        customerInfo.entitlements.active.containsKey(premiumEntitlementId);
    final premiumChanged = _isPremium != updatedPremiumStatus;
    final offlineChanged = _isOffline;
    _isPremium = updatedPremiumStatus;
    _isOffline = false;
    if (premiumChanged || offlineChanged) {
      notifyListeners();
    }
    unawaited(persistPremiumCache());
  }

  /// 重新向 RevenueCat 取得權益，適用於恢復購買或回到前景時。
  Future<void> refreshCustomerInfo() async {
    if (!_isInitialized) {
      throw StateError('請先初始化 SubscriptionManager');
    }

    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      _applyCustomerInfo(await Purchases.getCustomerInfo());
    } catch (error) {
      _lastError = error;
      if (isOfflineError(error)) _isOffline = true;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 僅供測試設定訂閱狀態；正式流程一律由 RevenueCat 權益決定。
  @visibleForTesting
  void debugSetPremium(bool value) {
    if (_isPremium == value) return;
    _isPremium = value;
    notifyListeners();
  }

  /// 購買目前的預設訂閱方案。
  ///
  /// 回傳購買後是否已具備 Premium 權益；使用者取消購買時回傳 false。
  Future<bool> purchasePremium() async {
    if (!_isInitialized) {
      throw StateError('請先初始化 SubscriptionManager');
    }

    final offerings = await Purchases.getOfferings();
    final packages =
        offerings.current?.availablePackages ?? const <Package>[];
    if (packages.isEmpty) {
      throw StateError('商店沒有可購買的方案');
    }

    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final result = await Purchases.purchase(
        PurchaseParams.package(packages.first),
      );
      _applyCustomerInfo(result.customerInfo);
      return _isPremium;
    } on PlatformException catch (error) {
      final code = PurchasesErrorHelper.getErrorCode(error);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        return false;
      }
      _lastError = error;
      if (isOfflineError(error)) _isOffline = true;
      rethrow;
    } catch (error) {
      _lastError = error;
      if (isOfflineError(error)) _isOffline = true;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 恢復先前購買的訂閱，回傳恢復後是否具備 Premium 權益。
  Future<bool> restorePurchases() async {
    if (!_isInitialized) {
      throw StateError('請先初始化 SubscriptionManager');
    }

    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      _applyCustomerInfo(await Purchases.restorePurchases());
      return _isPremium;
    } catch (error) {
      _lastError = error;
      if (isOfflineError(error)) _isOffline = true;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 判定錯誤是否為離線／網路錯誤。
  static bool isOfflineError(Object error) {
    if (error is! PlatformException) return false;
    final code = PurchasesErrorHelper.getErrorCode(error);
    return code == PurchasesErrorCode.networkError ||
        code == PurchasesErrorCode.offlineConnectionError;
  }

  /// 還原上次已知的訂閱狀態快取（離線啟動降級用）。
  Future<void> restoreCachedPremium() async {
    try {
      final prefs = await _preferencesInstance();
      final cached = prefs.getBool(premiumCacheKey);
      if (cached == true && !_isPremium) {
        _isPremium = true;
        notifyListeners();
      }
    } catch (_) {
      // 快取讀取失敗唔應該影響啟動。
    }
  }

  /// 寫入目前訂閱狀態，作為下次離線啟動的快取。
  Future<void> persistPremiumCache() async {
    try {
      final prefs = await _preferencesInstance();
      await prefs.setBool(premiumCacheKey, _isPremium);
    } catch (_) {
      // 快取寫入失敗唔應該影響主流程。
    }
  }

  Future<SharedPreferences> _preferencesInstance() async =>
      _preferences ??= await SharedPreferences.getInstance();

  @override
  void dispose() {
    if (_listenerRegistered) {
      Purchases.removeCustomerInfoUpdateListener(_handleCustomerInfoUpdate);
      _listenerRegistered = false;
    }
    super.dispose();
  }
}
