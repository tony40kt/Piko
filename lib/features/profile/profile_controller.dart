import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 兒童個人檔案資料。
///
/// 這個類別只描述單一帳戶的基本資訊，
/// 之後若要擴充頭像、年齡層、學習進度等欄位，
/// 都可以直接在這裡加。
@immutable
class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.name,
    this.dob = '',
    this.mainLanguage = 'en',
  });

  /// 帳戶唯一識別碼
  final String id;

  /// 顯示名稱
  final String name;

  /// 出生日期字串（建議格式：yyyy-MM-dd）
  final String dob;

  /// 主語言代碼（例如：en、zh-TW、zh-CN）
  final String mainLanguage;

  /// 複製並更新指定欄位。
  ChildProfile copyWith({
    String? id,
    String? name,
    String? dob,
    String? mainLanguage,
  }) {
    return ChildProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      dob: dob ?? this.dob,
      mainLanguage: mainLanguage ?? this.mainLanguage,
    );
  }

  /// 轉成 Map，方便 JSON 序列化與儲存。
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'dob': dob,
      'mainLanguage': mainLanguage,
    };
  }

  /// 從 Map 還原成個人檔案。
  ///
  /// 為避免舊資料或資料缺漏造成崩潰，這裡使用容錯式讀取。
  factory ChildProfile.fromMap(Map<String, dynamic> map) {
    return ChildProfile(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      dob: map['dob']?.toString() ?? '',
      mainLanguage: map['mainLanguage']?.toString() ?? 'en',
    );
  }

  /// 轉成 JSON 字串。
  String toJson() => jsonEncode(toMap());

  /// 從 JSON 字串還原成個人檔案。
  factory ChildProfile.fromJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('ChildProfile JSON 格式錯誤');
    }
    return ChildProfile.fromMap(decoded);
  }
}

/// 以 SharedPreferences 持久化兒童個人檔案。
///
/// Stage 1 的責任：
/// 1. 載入本機個人檔案
/// 2. 新增帳戶
/// 3. 修改帳戶
/// 4. 寫回本機
class ProfileController extends ChangeNotifier {
  ProfileController._(this._preferences, List<ChildProfile> profiles)
      : _profiles = profiles;

  /// SharedPreferences 儲存鍵
  static const String storageKey = 'child_profiles_v1';

  final SharedPreferences _preferences;

  /// 記憶體中的個人檔案清單
  List<ChildProfile> _profiles;

  /// 載入已儲存的個人檔案。
  ///
  /// 若本機沒有資料，回傳空清單。
  static Future<ProfileController> load([
    SharedPreferences? preferences,
  ]) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(storageKey) ?? <String>[];

    final profiles = <ChildProfile>[];
    for (final raw in rawList) {
      try {
        profiles.add(ChildProfile.fromJson(raw));
      } catch (_) {
        // 單筆資料壞掉時略過，不影響整體啟動。
      }
    }

    return ProfileController._(prefs, profiles);
  }

  /// 目前所有個人檔案（唯讀）。
  List<ChildProfile> get profiles => List.unmodifiable(_profiles);

  /// 個人檔案數量。
  int get profileCount => _profiles.length;

  /// 建立新個人檔案並儲存。
  ///
  /// 注意：
  /// 這裡使用具名參數，必須與 UI 呼叫方式一致。
  Future<ChildProfile> createProfile({
    required String name,
    required String dob,
    required String mainLanguage,
    String? id,
  }) async {
    final profile = ChildProfile(
      id: id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      dob: dob.trim(),
      mainLanguage: mainLanguage.trim().isEmpty ? 'en' : mainLanguage.trim(),
    );

    _profiles = [..._profiles, profile];
    await _save();
    return profile;
  }

  /// 新增個人檔案（同 [createProfile]）。
  Future<ChildProfile> addProfile({
    required String name,
    required String dob,
    required String mainLanguage,
    String? id,
  }) {
    return createProfile(
      name: name,
      dob: dob,
      mainLanguage: mainLanguage,
      id: id,
    );
  }

  /// 修改既有個人檔案。
  Future<void> editProfile(ChildProfile profile) async {
    final index = _profiles.indexWhere((p) => p.id == profile.id);
    if (index == -1) {
      throw StateError('找不到要修改的個人檔案：${profile.id}');
    }

    _profiles[index] = profile;
    await _save();
  }

  /// 刪除指定個人檔案。
  ///
  /// TODO(進度整合)：刪除帳戶時，理論上應同時清除該兒童的學習幣與貼紙；
  /// 目前這些資料以 profileId 分鍵儲存，之後可在這裡一併清除。
  Future<void> deleteProfile(String id) async {
    final next = _profiles.where((profile) => profile.id != id).toList();
    if (next.length == _profiles.length) return;
    _profiles = next;
    await _save();
  }

  /// 依 id 取得個人檔案。
  ChildProfile? getById(String id) {
    for (final profile in _profiles) {
      if (profile.id == id) return profile;
    }
    return null;
  }

  /// 清空所有資料（測試或重置用）。
  Future<void> clearAll() async {
    _profiles = <ChildProfile>[];
    await _save();
  }

  /// 寫入 SharedPreferences，並通知監聽者。
  Future<void> _save() async {
    await _preferences.setStringList(
      storageKey,
      _profiles.map((p) => p.toJson()).toList(),
    );
    notifyListeners();
  }
}