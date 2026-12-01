import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../subscription/subscription_manager.dart';
import '../../features/games/game_rewards.dart';

/// 每位兒童的本機遊戲進度。
///
/// 這個控制器是「唯一」的進度來源，取代原本散落在
/// [QuizController] 與 DailyChallengeController 的重複狀態：
/// - 學習幣餘額
/// - 冒險傳送門每日次數（免費版 1 次／訂閱無限）
/// - 每日挑戰鎖定與累積參加次數
/// - 已解鎖的島嶼區域
class ProfileProgressController extends ChangeNotifier {
  ProfileProgressController._({
    required SharedPreferences preferences,
    required String storageKey,
    required SubscriptionManager subscriptionManager,
    required DateTime Function() clock,
    required int coins,
    required String portalDate,
    required int portalPlays,
    required String challengeDate,
    required int challengeParticipationCount,
    required Set<int> unlockedZones,
    required Set<String> ownedStickers,
    required String gameRewardDate,
    required Map<String, int> gameRewardPlays,
  })  : _preferences = preferences,
        _storageKey = storageKey,
        _subscriptionManager = subscriptionManager,
        _clock = clock,
        _coins = coins,
        _portalDate = portalDate,
        _portalPlays = portalPlays,
        _challengeDate = challengeDate,
        _challengeParticipationCount = challengeParticipationCount,
        _unlockedZones = unlockedZones,
        _ownedStickers = ownedStickers,
        _gameRewardDate = gameRewardDate,
        _gameRewardPlays = gameRewardPlays;

  /// 免費版每日可進入冒險傳送門的次數。
  static const int freePortalDailyLimit = 1;

  static const String _storageKeyPrefix = 'profile_progress_v1_';

  final SharedPreferences _preferences;
  final String _storageKey;
  final SubscriptionManager _subscriptionManager;
  final DateTime Function() _clock;

  int _coins;
  String _portalDate;
  int _portalPlays;
  String _challengeDate;
  int _challengeParticipationCount;
  Set<int> _unlockedZones;
  Set<String> _ownedStickers;
  String _gameRewardDate;
  Map<String, int> _gameRewardPlays;

  /// 目前學習幣餘額。
  int get coins => _coins;

  /// 是否為訂閱用戶。
  bool get isPremium => _subscriptionManager.isPremium;

  /// 累積參加每日挑戰的次數（不論答對率）。
  int get challengeParticipationCount => _challengeParticipationCount;

  /// 今日已進入冒險傳送門的次數。
  int get portalPlaysToday =>
      _portalDate == _todayKey() ? _portalPlays : 0;

  /// 今日是否已開始過每日挑戰。
  bool get hasStartedChallengeToday => _challengeDate == _todayKey();

  /// 冒險傳送門是否仍可進入。
  bool get canStartPortal => isPremium || portalPlaysToday < freePortalDailyLimit;

  /// 是否已解鎖指定區域（區域 0 永久解鎖）。
  bool isZoneUnlocked(int index) => index <= 0 || _unlockedZones.contains(index);

  /// 已解鎖區域索引（唯讀）。
  Set<int> get unlockedZones => Set.unmodifiable({0, ..._unlockedZones});

  /// 已購入貼紙 ID（唯讀）。
  Set<String> get ownedStickers => Set.unmodifiable(_ownedStickers);

  /// 是否已購入指定貼紙。
  bool isStickerOwned(String id) => _ownedStickers.contains(id);

  /// 載入指定兒童的進度。
  static Future<ProfileProgressController> load({
    required String profileId,
    required SubscriptionManager subscriptionManager,
    SharedPreferences? preferences,
    DateTime Function()? clock,
  }) async {
    final normalizedId = profileId.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError.value(profileId, 'profileId', '個人檔案 ID 不可為空');
    }

    final store = preferences ?? await SharedPreferences.getInstance();
    final storageKey =
        '$_storageKeyPrefix${base64Url.encode(utf8.encode(normalizedId))}';

    var coins = 0;
    var portalDate = '';
    var portalPlays = 0;
    var challengeDate = '';
    var challengeCount = 0;
    final unlocked = <int>{};
    final ownedStickers = <String>{};
    var gameRewardDate = '';
    final gameRewardPlays = <String, int>{};

    final raw = store.getString(storageKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final savedCoins = decoded['coins'];
          if (savedCoins is int && savedCoins >= 0) coins = savedCoins;

          final savedPortalDate = decoded['portalDate'];
          if (savedPortalDate is String) portalDate = savedPortalDate;

          final savedPortalPlays = decoded['portalPlays'];
          if (savedPortalPlays is int && savedPortalPlays >= 0) {
            portalPlays = savedPortalPlays;
          }

          final savedChallengeDate = decoded['challengeDate'];
          if (savedChallengeDate is String) challengeDate = savedChallengeDate;

          final savedCount = decoded['challengeParticipationCount'];
          if (savedCount is int && savedCount >= 0) challengeCount = savedCount;

          final savedZones = decoded['unlockedZones'];
          if (savedZones is List) {
            for (final zone in savedZones) {
              if (zone is int && zone > 0) unlocked.add(zone);
            }
          }

          final savedStickers = decoded['ownedStickers'];
          if (savedStickers is List) {
            for (final id in savedStickers) {
              if (id is String && id.isNotEmpty) ownedStickers.add(id);
            }
          }

          final savedGameDate = decoded['gameRewardDate'];
          if (savedGameDate is String) gameRewardDate = savedGameDate;

          final savedGamePlays = decoded['gameRewardPlays'];
          if (savedGamePlays is Map) {
            savedGamePlays.forEach((key, value) {
              if (key is String && value is int && value > 0) {
                gameRewardPlays[key] = value;
              }
            });
          }
        }
      } on FormatException {
        // 舊資料或損毀資料不應阻止孩子開局，直接由空白進度開始。
        await store.remove(storageKey);
      }
    }

    return ProfileProgressController._(
      preferences: store,
      storageKey: storageKey,
      subscriptionManager: subscriptionManager,
      clock: clock ?? DateTime.now,
      coins: coins,
      portalDate: portalDate,
      portalPlays: portalPlays,
      challengeDate: challengeDate,
      challengeParticipationCount: challengeCount,
      unlockedZones: unlocked,
      ownedStickers: ownedStickers,
      gameRewardDate: gameRewardDate,
      gameRewardPlays: gameRewardPlays,
    );
  }

  /// 增加學習幣（答題獎勵）。
  Future<int> addCoins(int amount) async {
    if (amount == 0) return _coins;
    if (amount < 0) {
      throw ArgumentError.value(amount, 'amount', '不可用負數加幣');
    }
    _coins += amount;
    await _save();
    notifyListeners();
    return _coins;
  }

  /// 記錄一次進入冒險傳送門。
  ///
  /// 呼叫前應先檢查 [canStartPortal]。
  Future<void> recordPortalStart() async {
    final today = _todayKey();
    if (_portalDate != today) {
      _portalDate = today;
      _portalPlays = 0;
    }
    _portalPlays += 1;
    await _save();
    notifyListeners();
  }

  /// 開始今日每日挑戰並鎖定。
  ///
  /// 免費版每日限 1 次，今日已開始過會回傳 false；
  /// 訂閱用戶（[allowRepeat] 為 true）可再次挑戰，但「累積參加次數」
  /// 仍只在當天第一次開始時增加，不會重複灌水。
  Future<bool> startDailyChallenge({bool allowRepeat = false}) async {
    final today = _todayKey();
    final isFirstToday = _challengeDate != today;
    if (!isFirstToday && !allowRepeat) return false;

    _challengeDate = today;
    if (isFirstToday) _challengeParticipationCount += 1;
    await _save();
    notifyListeners();
    return true;
  }

  /// 消耗學習幣解鎖區域；餘額不足時回傳 false 且不改動狀態。
  Future<bool> unlockZone({required int index, required int cost}) async {
    if (index <= 0) return true;
    if (_unlockedZones.contains(index)) return true;
    if (cost < 0) {
      throw ArgumentError.value(cost, 'cost', '解鎖費用不可為負數');
    }
    if (_coins < cost) return false;

    _coins -= cost;
    _unlockedZones = {..._unlockedZones, index};
    await _save();
    notifyListeners();
    return true;
  }

  /// 以金幣購買貼紙；餘額不足回傳 false 且不改動狀態。
  ///
  /// 已擁有時直接回傳 true（冪等），不會重複扣款。
  Future<bool> purchaseSticker({
    required String id,
    required int cost,
  }) async {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', '貼紙 ID 不可為空');
    }
    if (cost < 0) {
      throw ArgumentError.value(cost, 'cost', '貼紙價格不可為負數');
    }
    if (_ownedStickers.contains(id)) return true;
    if (_coins < cost) return false;

    _coins -= cost;
    _ownedStickers = {..._ownedStickers, id};
    await _save();
    notifyListeners();
    return true;
  }

  /// 是否達到累積參加里程碑。
  bool hasReachedParticipationMilestone(int target) {
    if (target <= 0) {
      throw ArgumentError.value(target, 'target', '里程碑次數必須大於零');
    }
    return _challengeParticipationCount >= target;
  }

  /// 免費用戶可看到已達標貼紙，但必須訂閱才能領取。
  bool canClaimParticipationSticker(int target) =>
      hasReachedParticipationMilestone(target) && isPremium;

  /// 今日指定小遊戲的過關次數（跨日自動歸零）。
  int miniGamePlaysToday(String gameId) {
    if (_gameRewardDate != _todayKey()) return 0;
    return _gameRewardPlays[gameId] ?? 0;
  }

  /// 發放小遊戲過關獎勵（每日遞減，避免刷幣）。
  ///
  /// 回傳實際加幣金額；當日已達上限時回傳 0。
  /// 此流程只動學習幣與小遊戲次數，唔會影響每日挑戰計數與 streak。
  Future<int> grantMiniGameReward({
    required String gameId,
    required int baseReward,
  }) async {
    if (gameId.trim().isEmpty) {
      throw ArgumentError.value(gameId, 'gameId', '遊戲 ID 不可為空');
    }
    if (baseReward < 0) {
      throw ArgumentError.value(baseReward, 'baseReward', '獎勵不可為負數');
    }

    final today = _todayKey();
    if (_gameRewardDate != today) {
      _gameRewardDate = today;
      _gameRewardPlays = {};
    }

    final plays = _gameRewardPlays[gameId] ?? 0;
    final reward = miniGameRewardForPlay(
      baseReward: baseReward,
      playNumber: plays + 1,
    );
    _gameRewardPlays[gameId] = plays + 1;

    if (reward > 0) {
      _coins += reward;
    }
    await _save();
    notifyListeners();
    return reward;
  }

  String _todayKey() {
    final now = _clock();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _save() async {
    await _preferences.setString(
      _storageKey,
      jsonEncode(<String, dynamic>{
        'coins': _coins,
        'portalDate': _portalDate,
        'portalPlays': _portalPlays,
        'challengeDate': _challengeDate,
        'challengeParticipationCount': _challengeParticipationCount,
        'unlockedZones': _unlockedZones.toList()..sort(),
        'ownedStickers': _ownedStickers.toList()..sort(),
        'gameRewardDate': _gameRewardDate,
        'gameRewardPlays': _gameRewardPlays,
      }),
    );
  }
}
