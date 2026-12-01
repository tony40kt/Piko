import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/progress/profile_progress_controller.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/subscription/paywall_controller.dart';
import '../../core/subscription/paywall_sheet.dart';
import '../../core/subscription/subscription_manager.dart';
import '../profile/profile_controller.dart';
import 'quiz_controller.dart';

/// 冒險傳送門：選科目、選模式，再進入答題。
class PortalScreen extends StatefulWidget {
  const PortalScreen({
    super.key,
    required this.profile,
    required this.quizController,
    required this.progress,
    required this.subscription,
  });

  final ChildProfile profile;
  final QuizController quizController;
  final ProfileProgressController progress;
  final SubscriptionManager subscription;

  @override
  State<PortalScreen> createState() => _PortalScreenState();
}

class _PortalScreenState extends State<PortalScreen> {
  String _category = 'language';
  bool _custom = false;
  late int _difficultyAge;

  @override
  void initState() {
    super.initState();
    _difficultyAge = QuizController.ageFromDob(widget.profile.dob);
  }

  Future<void> _start() async {
    final l10n = AppLocalizations.of(context);

    if (!widget.progress.canStartPortal) {
      final premium = await showPaywall(
        context,
        reason: PaywallReason.portalDailyLimit,
        subscription: widget.subscription,
      );
      if (!mounted) return;
      if (!premium && !widget.progress.canStartPortal) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('portalLimitReached'))),
        );
        return;
      }
    }

    final questions = widget.quizController.questionsFor(
      category: _category,
      age: _difficultyAge,
      limit: 5,
    );
    if (questions.isEmpty) {
      await _showNoQuestions();
      return;
    }

    await widget.progress.recordPortalStart();
    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizPlayScreen(
          profile: widget.profile,
          progress: widget.progress,
          quizController: widget.quizController,
          questions: questions,
          ageLevel: _difficultyAge,
        ),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: Text(l10n.t('portalTitle')),
        backgroundColor: const Color(0xFFFF6B6B),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            l10n.t('chooseCategory'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _choice(
                label: '📖 ${l10n.t('categoryLanguage')}',
                selected: _category == 'language',
                onTap: () => setState(() => _category = 'language'),
              ),
              const SizedBox(width: 10),
              _choice(
                label: '🔢 ${l10n.t('categoryMath')}',
                selected: _category == 'math',
                onTap: () => setState(() => _category = 'math'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            l10n.t('chooseMode'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _choice(
                label: l10n.t('modeNormal'),
                selected: !_custom,
                onTap: () => setState(() {
                  _custom = false;
                  _difficultyAge = QuizController.ageFromDob(widget.profile.dob);
                }),
              ),
              const SizedBox(width: 10),
              _choice(
                label: l10n.t('modeCustom'),
                selected: _custom,
                onTap: () => setState(() => _custom = true),
              ),
            ],
          ),
          if (_custom) ...[
            const SizedBox(height: 20),
            Text(
              '${l10n.t('difficultyLabel')}：$_difficultyAge',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Slider(
              value: _difficultyAge.toDouble(),
              min: 2,
              max: 6,
              divisions: 4,
              label: '$_difficultyAge',
              onChanged: (value) =>
                  setState(() => _difficultyAge = value.round()),
            ),
          ],
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: _start,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B6B),
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(54),
            ),
            child: Text(
              l10n.t('startAdventure'),
              style: const TextStyle(fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showNoQuestions() async {
    final l10n = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: EmptyState(
          icon: Icons.school_outlined,
          title: l10n.t('emptyQuestionsTitle'),
          message: l10n.t('emptyQuestionsBody'),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.t('ok')),
          ),
        ],
      ),
    );
  }

  Widget _choice({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFFFD93D) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? const Color(0xFFFF6B6B) : const Color(0xFFE0D6C2),
                width: 2.5,
              ),
            ),
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4A3728),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 常規關卡答題頁。
class QuizPlayScreen extends StatefulWidget {
  const QuizPlayScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.quizController,
    required this.questions,
    required this.ageLevel,
  });

  final ChildProfile profile;
  final ProfileProgressController progress;
  final QuizController quizController;
  final List<QuizItem> questions;
  final int ageLevel;

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  int _index = 0;
  int _wrongCount = 0;
  int _earned = 0;
  String? _feedback;

  QuizItem get _current => widget.questions[_index];

  String get _language => widget.profile.mainLanguage;

  Future<void> _answer(String option) async {
    final translation = _current.translationFor(_language);
    final isCorrect = option == translation.correctAnswer;

    if (!isCorrect) {
      setState(() {
        _wrongCount += 1;
        _feedback = AppLocalizations.of(context).t('wrongHint');
      });
      return;
    }

    final award = widget.quizController.calculateRegularAward(
      targetAge: widget.ageLevel,
      wrongCount: _wrongCount,
    );
    await widget.progress.addCoins(award);

    if (!mounted) return;
    setState(() {
      _earned += award;
      _feedback = null;
      _wrongCount = 0;
      _index += 1;
    });

    if (_index >= widget.questions.length) {
      await _showSummary();
    }
  }

  Future<void> _showSummary() async {
    final l10n = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.t('quizComplete')),
        content: Text(
          l10n.t('quizResultCoins', args: {'amount': _earned.toString()}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.t('ok')),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // 最後一題答完後會立即彈出結算，呢個畫面只係短暫過渡；
    // 唔用轉圈動畫，避免測試與低階裝置出現無謂重繪。
    if (_index >= widget.questions.length) {
      return const Scaffold(body: SizedBox.shrink());
    }

    final translation = _current.translationFor(_language);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: Text(l10n.t('portalTitle')),
        backgroundColor: const Color(0xFFFF6B6B),
        foregroundColor: Colors.white,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                '${widget.progress.coins} 🪙',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            l10n.t('questionProgress', args: {
              'index': '${_index + 1}',
              'total': '${widget.questions.length}',
            }),
            style: const TextStyle(color: Color(0xFF8A7A64)),
          ),
          const SizedBox(height: 10),
          if (_current.imageUrl != null && _current.imageUrl!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                height: 140,
                child: Image.asset(
                  _current.imageUrl!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Text('🖼️', style: TextStyle(fontSize: 64)),
                  ),
                ),
              ),
            ),
          Text(
            translation.questionText,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF4A3728),
            ),
          ),
          const SizedBox(height: 20),
          for (final option in translation.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                height: 58,
                child: OutlinedButton(
                  onPressed: () => _answer(option),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFFFD93D), width: 2.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _optionLabel(option),
                ),
              ),
            ),
          if (_feedback != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _feedback!,
                style: const TextStyle(
                  color: Color(0xFFFF6B6B),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            l10n.t('coinsEarnedLabel', args: {'amount': _earned.toString()}),
            style: const TextStyle(color: Color(0xFF8A7A64)),
          ),
        ],
      ),
    );
  }

  /// 若選項其實是圖片路徑，就顯示圖片而不是字串。
  Widget _optionLabel(String option) {
    if (option.startsWith('assets/')) {
      return Image.asset(
        option,
        height: 44,
        errorBuilder: (_, __, ___) =>
            const Text('🖼️', style: TextStyle(fontSize: 24)),
      );
    }
    return Text(
      option,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Color(0xFF4A3728),
      ),
    );
  }
}

/// 碼頭每日挑戰。
class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({
    super.key,
    required this.profile,
    required this.quizController,
    required this.progress,
    required this.subscription,
  });

  static const int coinsPerCorrect = 3;

  final ChildProfile profile;
  final QuizController quizController;
  final ProfileProgressController progress;
  final SubscriptionManager subscription;

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  List<QuizItem>? _questions;
  int _index = 0;
  int _earned = 0;
  bool _finished = false;

  int get _age => QuizController.ageFromDob(widget.profile.dob);

  Future<void> _start() async {
    final l10n = AppLocalizations.of(context);

    // M5 限制 3：免費版每日挑戰僅 1 次，今日已開始過時先彈付費牆。
    // 訂閱後（或原本就是 Premium）才允許再次挑戰。
    if (!widget.subscription.gate
        .canStartDailyChallengeAgain(widget.progress.hasStartedChallengeToday)) {
      final premium = await showPaywall(
        context,
        reason: PaywallReason.secondDailyChallenge,
        subscription: widget.subscription,
      );
      if (!mounted) return;
      if (!premium &&
          !widget.subscription.gate.canStartDailyChallengeAgain(
            widget.progress.hasStartedChallengeToday,
          )) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('dailyAlreadyStarted'))),
        );
        return;
      }
    }

    final started = await widget.progress.startDailyChallenge(
      allowRepeat: widget.subscription.gate.isPremium,
    );
    if (!mounted) return;
    if (!started) {
      setState(() {});
      return;
    }

    final pool = <QuizItem>[
      ...widget.quizController.questionsFor(
        category: 'language',
        age: _age,
        limit: 2,
      ),
      ...widget.quizController.questionsFor(
        category: 'math',
        age: _age,
        limit: 1,
      ),
    ];
    setState(() {
      _questions = pool;
      _index = 0;
      _earned = 0;
      _finished = false;
    });
  }

  Future<void> _answer(String option) async {
    final questions = _questions;
    if (questions == null || _index >= questions.length) return;

    final current = questions[_index];
    final isCorrect =
        option == current.translationFor(widget.profile.mainLanguage).correctAnswer;

    // README 第 8 節：答錯該題即 0 幣，唔會重試。
    final coins = isCorrect ? DailyChallengeScreen.coinsPerCorrect : 0;
    // M5 限制 4：雙倍獎勵統一由 PremiumGate 判斷（免費版無雙倍）。
    final awarded = widget.subscription.gate.dailyChallengeReward(coins);

    if (awarded > 0) await widget.progress.addCoins(awarded);

    if (!mounted) return;
    setState(() {
      _earned += awarded;
      _index += 1;
    });

    if (_index >= questions.length) {
      setState(() => _finished = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final questions = _questions;

    Widget body;
    if (questions == null) {
      body = _buildIntro(l10n);
    } else if (questions.isEmpty) {
      body = _buildEmpty(l10n);
    } else if (_finished) {
      body = _buildSummary(l10n);
    } else {
      body = _buildQuestion(l10n, questions);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFE8F4FF),
      appBar: AppBar(
        title: Text(l10n.t('dailyTitle')),
        backgroundColor: const Color(0xFF2E6BD0),
        foregroundColor: Colors.white,
      ),
      body: body,
    );
  }

  Widget _buildEmpty(AppLocalizations l10n) {
    return EmptyState(
      icon: Icons.school_outlined,
      title: l10n.t('emptyQuestionsTitle'),
      message: l10n.t('emptyQuestionsBody'),
      actionLabel: l10n.t('ok'),
      onAction: () => Navigator.of(context).pop(),
    );
  }

  Widget _buildIntro(AppLocalizations l10n) {
    final progress = widget.progress;
    final alreadyStarted = progress.hasStartedChallengeToday;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('⚓',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 64)),
        const SizedBox(height: 8),
        Text(
          l10n.t('participationCount', args: {
            'count': progress.challengeParticipationCount.toString(),
          }),
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontWeight: FontWeight.w700, color: Color(0xFF4A3728)),
        ),
        const SizedBox(height: 16),
        if (alreadyStarted)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              l10n.t('dailyAlreadyStarted'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF4A3728)),
            ),
          )
        else
          ElevatedButton(
            onPressed: _start,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E6BD0),
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(54),
            ),
            child: Text(
              l10n.t('startAdventure'),
              style: const TextStyle(fontSize: 18),
            ),
          ),
        const SizedBox(height: 24),
        _MilestoneBanner(
          progress: progress,
          subscription: widget.subscription,
        ),
      ],
    );
  }

  Widget _buildQuestion(AppLocalizations l10n, List<QuizItem> questions) {
    final current = questions[_index];
    final translation = current.translationFor(widget.profile.mainLanguage);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          l10n.t('questionProgress', args: {
            'index': '${_index + 1}',
            'total': '${questions.length}',
          }),
          style: const TextStyle(color: Color(0xFF8A7A64)),
        ),
        const SizedBox(height: 10),
        if (current.imageUrl != null && current.imageUrl!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: 140,
              child: Image.asset(
                current.imageUrl!,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Center(
                  child: Text('🖼️', style: TextStyle(fontSize: 64)),
                ),
              ),
            ),
          ),
        Text(
          translation.questionText,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Color(0xFF4A3728),
          ),
        ),
        const SizedBox(height: 20),
        for (final option in translation.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: 58,
              child: OutlinedButton(
                onPressed: () => _answer(option),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF4D96FF), width: 2.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  option.startsWith('assets/') ? '🖼️' : option,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4A3728),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSummary(AppLocalizations l10n) {
    final premium = widget.progress.isPremium;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 72)),
            const SizedBox(height: 12),
            Text(
              l10n.t('dailyCompleteTitle'),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Color(0xFF4A3728),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.t('dailyResultCoins', args: {'amount': _earned.toString()}),
              style: const TextStyle(fontSize: 18, color: Color(0xFF4A3728)),
            ),
            if (premium) ...[
              const SizedBox(height: 8),
              Text(
                l10n.t('dailyDoubleApplied'),
                style: const TextStyle(color: Color(0xFF6BCB77)),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E6BD0),
                foregroundColor: Colors.white,
                minimumSize: const Size(120, 48),
              ),
              child: Text(l10n.t('ok')),
            ),
          ],
        ),
      ),
    );
  }
}

/// 累積參加里程碑提示。
class _MilestoneBanner extends StatelessWidget {
  const _MilestoneBanner({
    required this.progress,
    required this.subscription,
  });

  final ProfileProgressController progress;
  final SubscriptionManager subscription;

  static const List<int> targets = [5, 10];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final target in targets)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: progress.hasReachedParticipationMilestone(target)
                      ? const Color(0xFFFFD93D)
                      : const Color(0xFFE0D6C2),
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    progress.hasReachedParticipationMilestone(target)
                        ? '🎁'
                        : '🔒',
                    style: const TextStyle(fontSize: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.t('stickerMilestone',
                          args: {'target': target.toString()}),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF4A3728),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (progress.hasReachedParticipationMilestone(target) &&
                      !progress.isPremium)
                    TextButton(
                      onPressed: () => showPaywall(
                        context,
                        reason: PaywallReason.dailyChallengeSticker,
                        subscription: subscription,
                      ),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      child: Text(l10n.t('paywallSubscribe')),
                    )
                  else
                    Text(
                      '${progress.challengeParticipationCount}/$target',
                      style: const TextStyle(color: Color(0xFF8A7A64)),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
