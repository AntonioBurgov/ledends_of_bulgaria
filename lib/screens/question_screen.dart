import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/question.dart';
import '../models/level_model.dart';
import '../providers/game_providers.dart';
import '../services/game_service.dart';
import '../services/notification_service.dart';
import '../utils/app_theme.dart';

// ─── QuestionScreen ───────────────────────────────────────────────────────────
class QuestionScreen extends ConsumerStatefulWidget {
  final String levelId;
  const QuestionScreen({required this.levelId, super.key});

  @override
  ConsumerState<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends ConsumerState<QuestionScreen>
    with TickerProviderStateMixin {
  List<Question> _questions = [];
  LevelModel? _level;
  int _questionIndex = 0;
  int _correctAnswers = 0;
  int _totalScore = 0;

  // Answer state
  int? _selectedIndex;
  bool _answered = false;

  // Streak
  int _streak = 0;
  int _maxStreak = 0;

  // Hint lifeline (one use per level)
  bool _hintLifelineUsed = false;
  bool _showHintEarly = false; // shown before answering via lifeline

  // Timer
  late AnimationController _timerAnimController;
  static const int _secondsPerQuestion = 30;
  int _secondsLeft = _secondsPerQuestion;

  DateTime _questionStart = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _secondsPerQuestion),
    )..addListener(() {
        setState(() {
          _secondsLeft =
              (_secondsPerQuestion * (1 - _timerAnimController.value)).ceil();
        });
        if (_timerAnimController.isCompleted && !_answered) {
          _onTimeout();
        }
      });
    _loadLevel();
  }

  void _loadLevel() {
    try {
      final level = GameService.instance.getLevelById(widget.levelId);
      if (level == null) throw Exception('Нивото не е намерено');
      setState(() {
        _level = level;
        _questions = level.questions;
        _questionStart = DateTime.now();
      });
      _startTimer();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Грешка при зареждане: $e')));
    }
  }

  void _startTimer() {
    _timerAnimController.forward(from: 0);
    _questionStart = DateTime.now();
  }

  void _stopTimer() => _timerAnimController.stop();

  void _onTimeout() {
    if (_answered) return;
    setState(() {
      _answered = true;
      _selectedIndex = -1;
      _streak = 0;
    });
    Future.delayed(const Duration(seconds: 2), _nextQuestion);
  }

  void _onAnswer(int index) {
    if (_answered) return;
    _stopTimer();

    final question = _questions[_questionIndex];
    final timeSpent =
        DateTime.now().difference(_questionStart).inSeconds;
    final score = GameService.instance.calculateScore(
      question: question,
      selectedIndex: index,
      timeSpentSeconds: timeSpent,
    );

    setState(() {
      _selectedIndex = index;
      _answered = true;
      if (question.isCorrect(index)) {
        _correctAnswers++;
        _totalScore += score;
        _streak++;
        if (_streak > _maxStreak) _maxStreak = _streak;
      } else {
        _streak = 0;
      }
    });

    Future.delayed(const Duration(milliseconds: 1800), _nextQuestion);
  }

  void _nextQuestion() {
    if (_questionIndex + 1 < _questions.length) {
      setState(() {
        _questionIndex++;
        _selectedIndex = null;
        _answered = false;
        _secondsLeft = _secondsPerQuestion;
        _showHintEarly = false;
      });
      _startTimer();
    } else {
      _finishLevel();
    }
  }

  Future<void> _finishLevel() async {
    _stopTimer();
    final stars = GameService.instance
        .calculateStars(_correctAnswers, _questions.length);
    try {
      await GameService.instance.completeLevel(
        levelId: widget.levelId,
        totalScore: _totalScore,
        starsEarned: stars,
        timeSpentSeconds: 0,
      );
      ref.invalidate(epochsProvider);
      ref.invalidate(totalScoreProvider);
      if (stars > 0) {
        final starStr = '⭐' * stars;
        await NotificationService.instance.showInstant(
          title: 'Ниво завършено! $starStr',
          body: '${_level?.title ?? 'Ниво'} – спечели $_totalScore точки!',
        );
      }
    } catch (e) {
      debugPrint('Грешка при запис: $e');
    }
    if (!mounted) return;
    final isLast = GameService.instance.isLastLevel(widget.levelId);
    if (isLast) {
      context.go('/complete');
    } else {
      _showResultDialog(stars);
    }
  }

  void _showResultDialog(int stars) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResultDialog(
        stars: stars,
        score: _totalScore,
        correct: _correctAnswers,
        total: _questions.length,
        maxStreak: _maxStreak,
        onContinue: () {
          Navigator.pop(context);
          context.go('/map');
        },
      ),
    );
  }

  void _onUseHintLifeline() {
    if (_hintLifelineUsed || _answered) return;
    setState(() {
      _hintLifelineUsed = true;
      _showHintEarly = true;
    });
  }

  Future<bool> _onWillPop() async {
    if (!_answered && _questionIndex > 0) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: AppColors.darkCard,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Напуснеш ли?',
              style: TextStyle(color: AppColors.gold)),
          content: const Text(
            'Прогресът на това ниво ще бъде изгубен.',
            style: TextStyle(color: AppColors.textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Остани',
                  style: TextStyle(color: AppColors.gold)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Напусни',
                  style: TextStyle(color: AppColors.textMuted)),
            ),
          ],
        ),
      );
      return leave ?? false;
    }
    return true;
  }

  @override
  void dispose() {
    _timerAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return const Scaffold(
        body:
            Center(child: CircularProgressIndicator(color: AppColors.gold)),
      );
    }

    final question = _questions[_questionIndex];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final router = GoRouter.of(context);
        final canLeave = await _onWillPop();
        if (!mounted) return;
        if (canLeave) router.go('/map');
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0D1A00), Color(0xFF001A10)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Header ───────────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () async {
                          final router = GoRouter.of(context);
                          final leave = await _onWillPop();
                          if (!mounted) return;
                          if (leave) router.go('/map');
                        },
                        child: const Text('← Карта',
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 13)),
                      ),
                      // Streak badge
                      if (_streak >= 2)
                        _StreakBadge(streak: _streak)
                      else
                        Text(
                          'Въпрос ${_questionIndex + 1}/${_questions.length}',
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 12),
                        ),
                      _TimerWidget(secondsLeft: _secondsLeft),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Question counter when streak shown
                  if (_streak >= 2)
                    Center(
                      child: Text(
                        'Въпрос ${_questionIndex + 1}/${_questions.length}',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 11),
                      ),
                    ),
                  const SizedBox(height: 8),

                  // ── Progress bar ─────────────────────────────────────
                  LinearProgressIndicator(
                    value: (_questionIndex + 1) / _questions.length,
                    backgroundColor: const Color(0xFF333333),
                    color: AppColors.gold,
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  const SizedBox(height: 12),

                  // ── Level title ──────────────────────────────────────
                  if (_level != null) ...[
                    Text(
                      _level!.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                  ],

                  // ── Monument illustration ────────────────────────────
                  Container(
                    height: 90,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1A3A00), Color(0xFF2E1A00)],
                      ),
                    ),
                    child: Center(
                      child: Text(
                        _level?.monument ?? '🏛',
                        style: const TextStyle(fontSize: 48),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ── Question text ────────────────────────────────────
                  Text(
                    question.text,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textLight,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  // ── Answer options ───────────────────────────────────
                  Expanded(
                    child: ListView.separated(
                      itemCount: question.options.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 10),
                      itemBuilder: (_, i) => _OptionButton(
                        text: question.options[i],
                        index: i,
                        selectedIndex: _selectedIndex,
                        correctIndex: question.correctIndex,
                        answered: _answered,
                        onTap: () => _onAnswer(i),
                      ),
                    ),
                  ),

                  // ── Hint lifeline button ─────────────────────────────
                  if (!_answered && !_hintLifelineUsed) ...[
                    const SizedBox(height: 10),
                    Center(
                      child: GestureDetector(
                        onTap: _onUseHintLifeline,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color:
                                    AppColors.gold.withValues(alpha: 0.35)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('💡',
                                  style: TextStyle(fontSize: 14)),
                              SizedBox(width: 6),
                              Text('Покажи подсказка',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.gold)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],

                  // ── Early hint (lifeline used before answering) ──────
                  if (_showHintEarly && !_answered) ...[
                    const SizedBox(height: 10),
                    _HintBox(hint: question.hint, isEarly: true),
                  ],

                  // ── Fun fact / hint after answering ──────────────────
                  if (_answered) ...[
                    const SizedBox(height: 10),
                    _HintBox(hint: question.hint, isEarly: false),
                  ],

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Result Dialog with animated stars ────────────────────────────────────────

class _ResultDialog extends StatefulWidget {
  final int stars;
  final int score;
  final int correct;
  final int total;
  final int maxStreak;
  final VoidCallback onContinue;

  const _ResultDialog({
    required this.stars,
    required this.score,
    required this.correct,
    required this.total,
    required this.maxStreak,
    required this.onContinue,
  });

  @override
  State<_ResultDialog> createState() => _ResultDialogState();
}

class _ResultDialogState extends State<_ResultDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  int _visibleStars = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    // Reveal stars one by one
    for (int i = 0; i < widget.stars; i++) {
      Future.delayed(Duration(milliseconds: 300 + i * 400), () {
        if (mounted) setState(() => _visibleStars = i + 1);
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPerfect = widget.correct == widget.total;
    return AlertDialog(
      backgroundColor: AppColors.darkCard,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        isPerfect ? '🎉 Перфектно!' : 'Ниво завършено!',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.gold, fontSize: 20),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated stars
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) {
              final lit = i < _visibleStars;
              return AnimatedScale(
                scale: lit ? 1.2 : 1.0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.elasticOut,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    lit ? '⭐' : '☆',
                    style: TextStyle(
                      fontSize: 36,
                      color: lit ? AppColors.gold : const Color(0xFF444444),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Text(
            'Точки: ${widget.score}',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Верни: ${widget.correct} / ${widget.total}',
            style: const TextStyle(color: AppColors.textMuted),
          ),
          if (widget.maxStreak >= 3) ...[
            const SizedBox(height: 6),
            Text(
              '🔥 Серия: ${widget.maxStreak} подред!',
              style: const TextStyle(
                  color: Color(0xFFFF6F00), fontWeight: FontWeight.bold),
            ),
          ],
        ],
      ),
      actions: [
        ElevatedButton(
          onPressed: widget.onContinue,
          child: const Text('КЪМ КАРТАТА'),
        ),
      ],
    );
  }
}

// ── Hint box ──────────────────────────────────────────────────────────────────

class _HintBox extends StatelessWidget {
  final String hint;
  final bool isEarly; // shown via lifeline before answering

  const _HintBox({required this.hint, required this.isEarly});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.blue.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: AppColors.blue.withValues(alpha: 0.3)),
      ),
      child: Text(
        isEarly ? '💡 $hint' : '📚 $hint',
        style:
            const TextStyle(fontSize: 12, color: AppColors.textMuted),
        textAlign: TextAlign.center,
      ),
    );
  }
}

// ── Streak badge ──────────────────────────────────────────────────────────────

class _StreakBadge extends StatelessWidget {
  final int streak;
  const _StreakBadge({required this.streak});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFF6F00).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: const Color(0xFFFF6F00).withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔥', style: TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Text(
            '$streak серия!',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFFFF6F00),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Timer widget ──────────────────────────────────────────────────────────────

class _TimerWidget extends StatelessWidget {
  final int secondsLeft;
  const _TimerWidget({required this.secondsLeft});

  @override
  Widget build(BuildContext context) {
    final isLow = secondsLeft <= 10;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color:
            (isLow ? AppColors.red : AppColors.gold).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLow ? AppColors.red : AppColors.gold,
          width: 1,
        ),
      ),
      child: Text(
        '⏱ $secondsLeft с',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isLow ? AppColors.red : AppColors.gold,
        ),
      ),
    );
  }
}

// ── Option button ─────────────────────────────────────────────────────────────

class _OptionButton extends StatelessWidget {
  final String text;
  final int index;
  final int? selectedIndex;
  final int correctIndex;
  final bool answered;
  final VoidCallback onTap;

  const _OptionButton({
    required this.text,
    required this.index,
    required this.selectedIndex,
    required this.correctIndex,
    required this.answered,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color borderColor = const Color(0xFF444444);
    Color bgColor = const Color(0xFF1A1A1A);
    Color textColor = AppColors.textLight;
    String prefix = '';

    if (answered) {
      if (index == correctIndex) {
        borderColor = AppColors.green;
        bgColor = AppColors.green.withValues(alpha: 0.15);
        textColor = const Color(0xFF81C784);
        prefix = '✓ ';
      } else if (index == selectedIndex) {
        borderColor = AppColors.red;
        bgColor = AppColors.red.withValues(alpha: 0.15);
        textColor = const Color(0xFFEF9A9A);
        prefix = '✗ ';
      }
    }

    return GestureDetector(
      onTap: answered ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Text(
          '$prefix$text',
          style: TextStyle(
            fontSize: 13,
            color: textColor,
            fontWeight: answered && index == correctIndex
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
