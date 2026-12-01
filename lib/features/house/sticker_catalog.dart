import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 一張可貼上的貼紙。
@immutable
class StickerItem {
  const StickerItem({
    required this.id,
    required this.category,
    required this.asset,
    required this.emoji,
    required this.names,
    this.price = 0,
  });

  final String id;
  final String category;
  final String asset;

  /// 美術未就緒時的後備圖示。
  final String emoji;

  /// 金幣價格；0 代表免費／預設已擁有。
  final int price;

  final Map<String, String> names;

  String nameFor(String localeCode) {
    final exact = names[localeCode];
    if (exact != null) return exact;
    if (localeCode.startsWith('zh')) {
      return names['zh-TW'] ?? names['zh-CN'] ?? names['en'] ?? id;
    }
    return names['en'] ?? id;
  }
}

/// 貼紙分類。
@immutable
class StickerCategory {
  const StickerCategory({
    required this.id,
    required this.names,
    required this.stickers,
  });

  final String id;
  final Map<String, String> names;
  final List<StickerItem> stickers;

  String nameFor(String localeCode) {
    final exact = names[localeCode];
    if (exact != null) return exact;
    if (localeCode.startsWith('zh')) {
      return names['zh-TW'] ?? names['zh-CN'] ?? names['en'] ?? id;
    }
    return names['en'] ?? id;
  }
}

/// 累積參加達標後解鎖的限定貼紙。
@immutable
class StickerMilestone {
  const StickerMilestone({required this.target, required this.stickerId});

  final int target;
  final String stickerId;
}

/// 貼紙目錄：由 assets/json/stickers.json 載入。
class StickerCatalog {
  StickerCatalog._({
    required List<StickerItem> items,
    required List<StickerCategory> categories,
    required List<StickerMilestone> milestones,
    required Map<String, StickerItem> byId,
  })  : _items = items,
        _categories = categories,
        _milestones = milestones,
        _byId = byId;

  static const String _assetPath = 'assets/json/stickers.json';

  final List<StickerItem> _items;
  final List<StickerCategory> _categories;
  final List<StickerMilestone> _milestones;
  final Map<String, StickerItem> _byId;

  List<StickerItem> get all => List.unmodifiable(_items);
  List<StickerCategory> get categories => List.unmodifiable(_categories);
  List<StickerMilestone> get milestones => List.unmodifiable(_milestones);

  StickerItem? byId(String id) => _byId[id];

  /// 貼紙的金幣價格；找不到時視為免費（0）。
  int priceFor(String id) => _byId[id]?.price ?? 0;

  static Future<StickerCatalog> load({AssetBundle? bundle}) async {
    final raw = await (bundle ?? rootBundle).loadString(_assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;

    final categoryNames = <String, Map<String, String>>{};
    for (final rawCategory
        in (decoded['categories'] as List<dynamic>? ?? const [])) {
      final map = rawCategory as Map<String, dynamic>;
      final id = map['id']?.toString() ?? '';
      categoryNames[id] = _stringMap(map['names']);
    }

    final items = <StickerItem>[];
    final byId = <String, StickerItem>{};
    for (final rawSticker
        in (decoded['stickers'] as List<dynamic>? ?? const [])) {
      final map = rawSticker as Map<String, dynamic>;
      final item = StickerItem(
        id: map['id']?.toString() ?? '',
        category: map['category']?.toString() ?? '',
        asset: map['asset']?.toString() ?? '',
        emoji: map['emoji']?.toString() ?? '⭐',
        names: _stringMap(map['names']),
        price: (map['price'] as num?)?.toInt() ?? 0,
      );
      if (item.id.isEmpty) continue;
      items.add(item);
      byId[item.id] = item;
    }

    final categories = categoryNames.entries
        .map(
          (entry) => StickerCategory(
            id: entry.key,
            names: entry.value,
            stickers: List.unmodifiable(
              items.where((item) => item.category == entry.key),
            ),
          ),
        )
        .toList();

    final milestones = <StickerMilestone>[];
    for (final rawMilestone
        in (decoded['milestones'] as List<dynamic>? ?? const [])) {
      final map = rawMilestone as Map<String, dynamic>;
      final target = (map['target'] as num?)?.toInt() ?? 0;
      final stickerId = map['stickerId']?.toString() ?? '';
      if (target > 0 && stickerId.isNotEmpty) {
        milestones.add(StickerMilestone(target: target, stickerId: stickerId));
      }
    }

    return StickerCatalog._(
      items: items,
      categories: categories,
      milestones: milestones,
      byId: byId,
    );
  }

  static Map<String, String> _stringMap(dynamic raw) {
    if (raw is! Map) return const {};
    return raw.map((key, value) => MapEntry(key.toString(), value.toString()));
  }
}
