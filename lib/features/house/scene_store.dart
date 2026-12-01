import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 場景上的一張貼紙。座標以畫布比例（0-1）儲存，換螢幕尺寸都唔會走位。
@immutable
class PlacedSticker {
  const PlacedSticker({
    required this.stickerId,
    required this.dx,
    required this.dy,
    this.scale = 1.0,
    this.rotation = 0.0,
  });

  final String stickerId;
  final double dx;
  final double dy;
  final double scale;
  final double rotation;

  PlacedSticker copyWith({
    double? dx,
    double? dy,
    double? scale,
    double? rotation,
  }) {
    return PlacedSticker(
      stickerId: stickerId,
      dx: dx ?? this.dx,
      dy: dy ?? this.dy,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': stickerId,
        'dx': dx,
        'dy': dy,
        'scale': scale,
        'rotation': rotation,
      };

  factory PlacedSticker.fromMap(Map<String, dynamic> map) {
    return PlacedSticker(
      stickerId: map['id']?.toString() ?? '',
      dx: _toDouble(map['dx']),
      dy: _toDouble(map['dy']),
      scale: _toDouble(map['scale'], fallback: 1.0),
      rotation: _toDouble(map['rotation']),
    );
  }

  static double _toDouble(dynamic value, {double fallback = 0.0}) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }
}

/// 每個兒童、每個場景的貼紙佈置，以及「最近使用」清單。
class SceneStore extends ChangeNotifier {
  SceneStore._({
    required SharedPreferences preferences,
    required String sceneKey,
    required String recentKey,
    required List<PlacedSticker> placed,
    required List<String> recentIds,
    required int seed,
  })  : _preferences = preferences,
        _sceneKey = sceneKey,
        _recentKey = recentKey,
        _placed = placed,
        _recentIds = recentIds,
        _seed = seed;

  static const int maxRecent = 10;
  static const String _scenePrefix = 'scene_v1_';
  static const String _recentPrefix = 'recent_stickers_v1_';

  final SharedPreferences _preferences;
  final String _sceneKey;
  final String _recentKey;
  int _seed;

  List<PlacedSticker> _placed;
  List<String> _recentIds;

  List<PlacedSticker> get placed => List.unmodifiable(_placed);
  List<String> get recentIds => List.unmodifiable(_recentIds);
  bool get isEmpty => _placed.isEmpty;

  static Future<SceneStore> load({
    required String profileId,
    required String sceneId,
    SharedPreferences? preferences,
  }) async {
    final store = preferences ?? await SharedPreferences.getInstance();
    final encodedId = base64Url.encode(utf8.encode(profileId.trim()));
    final sceneKey = '$_scenePrefix${encodedId}_$sceneId';
    final recentKey = '$_recentPrefix$encodedId';

    final placed = <PlacedSticker>[];
    final rawScene = store.getString(sceneKey);
    if (rawScene != null) {
      try {
        final decoded = jsonDecode(rawScene);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is Map<String, dynamic>) {
              final sticker = PlacedSticker.fromMap(entry);
              if (sticker.stickerId.isNotEmpty) placed.add(sticker);
            }
          }
        }
      } on FormatException {
        await store.remove(sceneKey);
      }
    }

    final recent = store.getStringList(recentKey) ?? <String>[];

    return SceneStore._(
      preferences: store,
      sceneKey: sceneKey,
      recentKey: recentKey,
      placed: placed,
      recentIds: recent.take(maxRecent).toList(),
      seed: profileId.hashCode ^ sceneId.hashCode,
    );
  }

  /// 在畫面中央附近貼上一張新貼紙，並更新最近使用。
  Future<PlacedSticker> addSticker(String stickerId) async {
    // 用固定種子做出「唔會完全疊埋」的偏移，避免每次都同一點。
    _seed = (_seed * 1103515245 + 12345) & 0x7fffffff;
    final jitterX = 0.5 + (((_seed >> 8) % 120) - 60) / 1000;
    final jitterY = 0.5 + (((_seed >> 16) % 120) - 60) / 1000;

    final sticker = PlacedSticker(
      stickerId: stickerId,
      dx: jitterX.clamp(0.15, 0.85),
      dy: jitterY.clamp(0.2, 0.8),
    );
    _placed = [..._placed, sticker];
    _pushRecent(stickerId);

    await _saveScene();
    await _saveRecent();
    notifyListeners();
    return sticker;
  }

  Future<void> updatePlacement(int index, PlacedSticker value) async {
    if (index < 0 || index >= _placed.length) return;
    _placed[index] = value;
    await _saveScene();
    notifyListeners();
  }

  Future<void> removeAt(int index) async {
    if (index < 0 || index >= _placed.length) return;
    _placed = [..._placed]..removeAt(index);
    await _saveScene();
    notifyListeners();
  }

  Future<void> clear() async {
    _placed = <PlacedSticker>[];
    await _saveScene();
    notifyListeners();
  }

  void _pushRecent(String stickerId) {
    _recentIds = [stickerId, ..._recentIds.where((id) => id != stickerId)]
        .take(maxRecent)
        .toList();
  }

  Future<void> _saveScene() async {
    await _preferences.setString(
      _sceneKey,
      jsonEncode(_placed.map((sticker) => sticker.toMap()).toList()),
    );
  }

  Future<void> _saveRecent() async {
    await _preferences.setStringList(_recentKey, _recentIds);
  }
}
