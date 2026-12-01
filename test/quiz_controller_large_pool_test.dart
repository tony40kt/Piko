import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sticker_island/features/quiz/quiz_controller.dart';

void main() {
  group('憭折?摨怨??亥??賡?', () {
    test('憭?N 憿澈?舀??圾?蒂?賡?', () async {
      final payload = _buildQuestionsJson(total: 4000);
      final controller =
          await QuizController.load(bundle: _StringBundle(payload));

      expect(controller.allQuestions.length, 4000);

      final picked = controller.questionsFor(
        category: 'math',
        age: 6,
        limit: 30,
        random: Random(7),
      );
      expect(picked.length, 30);
      expect(picked.map((item) => item.id).toSet().length, 30);
    });

    test('?賡?蝚血?撟湧翩銝?嚗??毽?亥?朣⊿?', () {
      final items = <QuizItem>[
        _item(id: 'a2', category: 'language', targetAge: 2),
        _item(id: 'a3', category: 'language', targetAge: 3),
        _item(id: 'a5', category: 'language', targetAge: 5),
      ];

      final controller = QuizController.forTest(items: items);
      final age2 = controller.questionsFor(
        category: 'language',
        age: 2,
        limit: 10,
        random: Random(1),
      );

      expect(age2.map((q) => q.id), contains('a2'));
      expect(age2.map((q) => q.id), isNot(contains('a3')));
      expect(age2.map((q) => q.id), isNot(contains('a5')));
    });
  });
}

QuizItem _item({
  required String id,
  required String category,
  required int targetAge,
}) {
  return QuizItem(
    id: id,
    category: category,
    type: 0,
    targetAge: targetAge,
    imageUrl: null,
    translations: const {
      'en': QuizTranslation(
        questionText: 'Q',
        correctAnswer: 'A',
        options: ['A', 'B', 'C'],
      ),
    },
  );
}

String _buildQuestionsJson({required int total}) {
  final quizzes = List.generate(total, (index) {
    final isMath = index.isEven;
    final targetAge = (index % 5) + 2;
    return {
      'id': 'q$index',
      'category': isMath ? 'math' : 'language',
      'type': 0,
      'target_age': targetAge,
      'image_url': '',
      'translations': {
        'en': {
          'question_text': 'Question $index',
          'correct_answer': 'A',
          'options': ['A', 'B', 'C'],
        },
      },
    };
  });

  return jsonEncode({'quizzes': quizzes});
}

class _StringBundle extends CachingAssetBundle {
  _StringBundle(this.payload);

  final String payload;

  @override
  Future<String> loadString(String key, {bool cache = true}) async => payload;

  @override
  Future<ByteData> load(String key) async => ByteData(0);
}
