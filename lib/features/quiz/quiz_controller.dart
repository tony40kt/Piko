import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 題庫中單一題目的翻譯內容。
@immutable
class QuizTranslation {
  const QuizTranslation({
    required this.questionText,
    required this.correctAnswer,
    required this.options,
  });

  final String questionText;
  final String correctAnswer;
  final List<String> options;

  factory QuizTranslation.fromMap(Map<String, dynamic> map) {
    return QuizTranslation(
      questionText: map['question_text']?.toString() ?? '',
      correctAnswer: map['correct_answer']?.toString() ?? '',
      options: (map['options'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

/// 題庫中單一題目的資料模型。
@immutable
class QuizItem {
  const QuizItem({
    required this.id,
    required this.category,
    required this.type,
    required this.targetAge,
    required this.imageUrl,
    required this.translations,
  });

  final String id;
  final String category;
  final int type;
  final int targetAge;
  final String? imageUrl;
  final Map<String, QuizTranslation> translations;

  factory QuizItem.fromMap(Map<String, dynamic> map) {
    final translationsRaw = map['translations'] as Map<String, dynamic>? ?? {};

    return QuizItem(
      id: map['id']?.toString() ?? '',
      category: map['category']?.toString() ?? '',
      type: (map['type'] as num?)?.toInt() ?? 0,
      targetAge: (map['target_age'] as num?)?.toInt() ?? 2,
      imageUrl: map['image_url']?.toString(),
      translations: translationsRaw.map(
        (key, value) => MapEntry(
          key,
          QuizTranslation.fromMap(value as Map<String, dynamic>),
        ),
      ),
    );
  }

  /// 取得指定語系的翻譯；若無對應則退回英文或第一筆可用資料。
  QuizTranslation translationFor(String localeCode) {
    final exact = translations[localeCode];
    if (exact != null) return exact;

    // zh-TW / zh-CN 互為後備，最後才退回英文。
    if (localeCode.startsWith('zh')) {
      final fallback = translations['zh-TW'] ?? translations['zh-CN'];
      if (fallback != null) return fallback;
    }
    return translations['en'] ?? translations.values.first;
  }
}

/// 常規關卡作答結果。
@immutable
class QuizScoreResult {
  const QuizScoreResult({
    required this.correct,
    required this.wrongCount,
    required this.awardedCoins,
    required this.baseCoins,
  });

  final bool correct;
  final int wrongCount;
  final int awardedCoins;
  final int baseCoins;
}

/// 題庫內容與計分公式。
///
/// 這個類別只負責「題目」與「算式」，所有與玩家有關的狀態
/// （學習幣、每日次數、解鎖）都交由 [ProfileProgressController] 管理，
/// 避免同一個規則在兩個地方各寫一次。
class QuizController extends ChangeNotifier {
  QuizController({required List<QuizItem> items})
      : _items = items,
        _eligibleIndex = _buildEligibleIndex(items);

  /// 供測試使用的建構子。
  QuizController.forTest({required List<QuizItem> items})
      : _items = items,
        _eligibleIndex = _buildEligibleIndex(items);

  static const String _assetPath = 'assets/json/questions_pool.json';

  /// 常規關卡每題完美獎勵。
  static const int baseAward = 15;

  /// 每答錯一次的扣分。
  static const int wrongPenalty = 2;

  /// 每題最低保底。
  static const int floorAward = 5;

  static const int _minAge = 2;
  static const int _maxAge = 6;
  static const int _isolateDecodeThresholdChars = 200000;

  final List<QuizItem> _items;

  /// category -> age -> eligible questions
  final Map<String, Map<int, List<QuizItem>>> _eligibleIndex;

  List<QuizItem> get allQuestions => List.unmodifiable(_items);

  /// 從 assets 載入正式題庫。
  ///
  /// 題庫資產缺失或損毀時回傳空題庫，避免整個 App 開唔到。
  static Future<QuizController> load({AssetBundle? bundle}) async {
    try {
      final raw = await (bundle ?? rootBundle).loadString(_assetPath);
      final quizMaps = await _decodeQuizMaps(raw);
      final quizzes = quizMaps.map(QuizItem.fromMap).toList(growable: false);
      return QuizController(items: quizzes);
    } catch (error) {
      debugPrint('題庫載入失敗：$error');
      return QuizController(items: const []);
    }
  }

  /// 依科目與年齡抽題。
  ///
  /// [age] 為 2-6 歲；會取出年齡門檻以下的題目並隨機抽樣，
  /// 方便「正常冒險」與「自選冒險」共用同一套邏輯。
  List<QuizItem> questionsFor({
    required String category,
    required int age,
    int limit = 5,
    Random? random,
  }) {
    if (limit <= 0) return const [];

    final normalizedAge = age.clamp(_minAge, _maxAge);
    final pool = _eligibleIndex[category]?[normalizedAge] ?? const <QuizItem>[];
    if (pool.isEmpty) return const [];

    final count = min(limit, pool.length);
    final rng = random ?? Random();

    // 大題庫時避免每次 full shuffle（O(N)），改用 partial
    // Fisher-Yates 僅抽前 K 題（O(K)）。
    return List.unmodifiable(_sampleWithoutFullShuffle(pool, count, rng));
  }

  /// 由生日字串計算實際年齡（考慮月／日，唔止年份差）。
  static int ageFromDob(String dob, {DateTime? now}) {
    final parts = dob.trim().split('-');
    if (parts.length != 3) return 2;

    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return 2;

    final today = now ?? DateTime.now();
    var age = today.year - year;
    if (today.month < month || (today.month == month && today.day < day)) {
      age -= 1;
    }
    return age.clamp(2, 6);
  }

  /// 常規關卡單題獎勵計算。
  ///
  /// 規則（見 README 第 6 節）：
  /// - 基礎 15 幣
  /// - 每錯一次扣 2 幣
  /// - 最低保底 5 幣
  /// - 難度每高於 2 歲一階，加成 10%
  /// - 有小數時無條件進位
  int calculateRegularAward({
    required int targetAge,
    required int wrongCount,
  }) {
    final multiplier = 1.0 + ((targetAge - 2) * 0.1);
    final penalized = max(
      floorAward.toDouble(),
      baseAward - (wrongCount * wrongPenalty).toDouble(),
    );
    return (penalized * multiplier).ceil();
  }

  static Future<List<Map<String, dynamic>>> _decodeQuizMaps(String raw) async {
    if (raw.length < _isolateDecodeThresholdChars) {
      return _decodeQuizMapsSync(raw);
    }

    try {
      return await compute(_decodeQuizMapsSync, raw);
    } catch (_) {
      // 某些執行環境可能無法開 isolate（例如測試或平台限制），
      // 退回同步解析，確保功能可用。
      return _decodeQuizMapsSync(raw);
    }
  }

  static Map<String, Map<int, List<QuizItem>>> _buildEligibleIndex(
    List<QuizItem> items,
  ) {
    final mutable = <String, Map<int, List<QuizItem>>>{};

    for (final item in items) {
      final categoryMap = mutable.putIfAbsent(
        item.category,
        () => <int, List<QuizItem>>{
          for (var age = _minAge; age <= _maxAge; age++) age: <QuizItem>[],
        },
      );

      final startAge = item.targetAge.clamp(_minAge, _maxAge);
      for (var age = startAge; age <= _maxAge; age++) {
        categoryMap[age]!.add(item);
      }
    }

    return mutable.map(
      (category, ageMap) => MapEntry(
        category,
        ageMap.map(
          (age, pool) => MapEntry(age, List<QuizItem>.unmodifiable(pool)),
        ),
      ),
    );
  }

  static List<QuizItem> _sampleWithoutFullShuffle(
    List<QuizItem> pool,
    int count,
    Random random,
  ) {
    if (count >= pool.length) {
      final all = pool.toList(growable: false);
      all.shuffle(random);
      return all;
    }

    final indexSwap = <int, int>{};
    final sampled = <QuizItem>[];
    for (var i = 0; i < count; i++) {
      final pick = i + random.nextInt(pool.length - i);
      final pickedIndex = indexSwap[pick] ?? pick;
      final currentIndex = indexSwap[i] ?? i;
      indexSwap[pick] = currentIndex;
      sampled.add(pool[pickedIndex]);
    }
    return sampled;
  }
}

List<Map<String, dynamic>> _decodeQuizMapsSync(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! Map<String, dynamic>) return const <Map<String, dynamic>>[];

  final quizzes = decoded['quizzes'];
  if (quizzes is! List) return const <Map<String, dynamic>>[];

  return quizzes
      .whereType<Map>()
      .map(
        (rawMap) => rawMap.map(
          (key, value) => MapEntry(key.toString(), value),
        ),
      )
      .toList(growable: false);
}
