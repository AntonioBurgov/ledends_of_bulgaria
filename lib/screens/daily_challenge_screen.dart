import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/question.dart';
import '../providers/game_providers.dart';
import '../services/game_service.dart';
import '../services/storage_service.dart';
import '../utils/app_theme.dart';

class DailyChallengeScreen extends ConsumerStatefulWidget {
  const DailyChallengeScreen({super.key});

  @override
  ConsumerState<DailyChallengeScreen> createState() =>
      _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends ConsumerState<DailyChallengeScreen> {
  Question? _question;
  String? _levelId;
  int? _selectedIndex;
  bool _answered = false;
  bool _alreadyPlayedToday = false;
  int _todayScore = 0;

  static const int _bonusMultiplier = 3;

  @override
  void initState() {
    super.initState();
    _loadChallenge();
  }

  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  void _loadChallenge() {
    final today = _todayKey();
    final lastPlayed =
        StorageService.instance.getSetting('daily_date') as String?;

    if (lastPlayed == today) {
      setState(() {
        _alreadyPlayedToday = true;
        _todayScore =
            StorageService.instance.getSetting('daily_score', defaultValue: 0)
                as int;
      });
      return;
    }

    // Collect all questions from loaded epochs
    final all = <({Question q, String levelId})>[];
    for (final epoch in GameService.instance.epochs) {
      for (final level in epoch.levels) {
        for (final q in level.questions) {
          all.add((q: q, levelId: level.id));
        }
      }
    }
    if (all.isEmpty) return;

    // Deterministic pick by date
    final now = DateTime.now();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    final entry = all[seed % all.length];

    setState(() {
      _question = entry.q;
      _levelId = entry.levelId;
    });
  }

  Future<void> _onAnswer(int index) async {
    if (_answered || _question == null) return;
    final isCorrect = _question!.isCorrect(index);
    final score =
        isCorrect ? (100 + _question!.bonusPoints) * _bonusMultiplier : 0;

    setState(() {
      _selectedIndex = index;
      _answered = true;
      _todayScore = score;
    });

    await StorageService.instance.saveSetting('daily_date', _todayKey());
    await StorageService.instance.saveSetting('daily_score', score);

    if (score > 0) {
      await StorageService.instance.saveScore(
        levelId: _levelId ?? 'daily',
        score: score,
        starsEarned: 3,
        timeSpentSeconds: 0,
      );
      ref.invalidate(totalScoreProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A001A), Color(0xFF0D001A), Color(0xFF000D1A)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // ── Header ────────────────────────────────────────────────
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Text('←',
                          style: TextStyle(
                              fontSize: 22, color: AppColors.textMuted)),
                    ),
                    const Expanded(
                      child: Text(
                        '☀️  ДНЕВНО ПРЕДИЗВИКАТЕЛСТВО',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.gold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 32),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Already played ─────────────────────────────────────────
                if (_alreadyPlayedToday) ...[
                  const Spacer(),
                  const Text('✅', style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 16),
                  const Text('Вече игра днес!',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.gold)),
                  const SizedBox(height: 8),
                  Text('Спечелени точки: $_todayScore',
                      style: const TextStyle(
                          fontSize: 16, color: AppColors.textMuted)),
                  const SizedBox(height: 8),
                  const Text(
                    'Върни се утре за ново предизвикателство.',
                    style:
                        TextStyle(fontSize: 13, color: AppColors.textMuted),
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () => context.go('/map'),
                    child: const Text('КЪМ КАРТАТА'),
                  ),
                  const Spacer(),

                // ── Loading ────────────────────────────────────────────────
                ] else if (_question == null) ...[
                  const Spacer(),
                  const CircularProgressIndicator(color: AppColors.gold),
                  const Spacer(),

                // ── Question ───────────────────────────────────────────────
                ] else ...[
                  // 3× bonus badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color:
                          const Color(0xFFE040FB).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: const Color(0xFFE040FB)
                              .withValues(alpha: 0.5)),
                    ),
                    child: const Text(
                      '3×  БОНУС ТОЧКИ',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFE040FB),
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Question text
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A2E),
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: const Color(0xFF333355)),
                    ),
                    child: Text(
                      _question!.text,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textLight,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Answer options
                  ...List.generate(
                    _question!.options.length,
                    (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DailyOptionButton(
                        text: _question!.options[i],
                        index: i,
                        selectedIndex: _selectedIndex,
                        correctIndex: _question!.correctIndex,
                        answered: _answered,
                        onTap: () => _onAnswer(i),
                      ),
                    ),
                  ),

                  // Result + fun fact
                  if (_answered) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: (_selectedIndex == _question!.correctIndex
                                ? AppColors.green
                                : AppColors.red)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (_selectedIndex == _question!.correctIndex
                                  ? AppColors.green
                                  : AppColors.red)
                              .withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _selectedIndex == _question!.correctIndex
                                ? '🎉 Браво! +${(100 + _question!.bonusPoints) * _bonusMultiplier} точки!'
                                : '❌ Грешен отговор',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: _selectedIndex ==
                                      _question!.correctIndex
                                  ? AppColors.gold
                                  : AppColors.red,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '📚 ${_question!.hint}',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.go('/map'),
                      child: const Text('КЪМ КАРТАТА'),
                    ),
                  ],

                  const Spacer(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyOptionButton extends StatelessWidget {
  final String text;
  final int index;
  final int? selectedIndex;
  final int correctIndex;
  final bool answered;
  final VoidCallback onTap;

  const _DailyOptionButton({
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
    Color bgColor = const Color(0xFF1A1A2E);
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
