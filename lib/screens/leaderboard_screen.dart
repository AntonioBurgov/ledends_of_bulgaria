import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/score_history.dart';
import '../services/game_service.dart';
import '../services/storage_service.dart';
import '../utils/app_theme.dart';

// ─── LeaderboardScreen ────────────────────────────────────────────────────────
// Класация с топ резултати
// Автор: Никола Лазаров
class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    List<ScoreHistory> scores = [];
    try {
      scores = StorageService.instance.getAllScores();
    } catch (e) {
      debugPrint('Грешка при зареждане на класацията: $e');
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D001A), Color(0xFF1A0040)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Text('←',
                          style: TextStyle(
                              fontSize: 22, color: AppColors.textMuted)),
                    ),
                    const Expanded(
                      child: Text('🏆  КЛАСАЦИЯ',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.gold,
                            letterSpacing: 2,
                          )),
                    ),
                    const SizedBox(width: 32),
                  ],
                ),
              ),

              // Списък
              if (scores.isEmpty)
                const Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('🏅', style: TextStyle(fontSize: 48)),
                        SizedBox(height: 12),
                        Text('Все още няма резултати.',
                            style: TextStyle(color: AppColors.textMuted)),
                        Text('Изиграй първото ниво!',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: scores.length,
                    itemBuilder: (ctx, i) =>
                        _ScoreRow(score: scores[i], rank: i + 1),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  final ScoreHistory score;
  final int rank;

  const _ScoreRow({required this.score, required this.rank});

  @override
  Widget build(BuildContext context) {
    final rankEmoji = rank == 1 ? '🥇' : rank == 2 ? '🥈' : rank == 3 ? '🥉' : '$rank';
    final isTop3    = rank <= 3;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isTop3
            ? AppColors.gold.withValues(alpha: 0.08)
            : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isTop3 ? AppColors.gold.withValues(alpha: 0.4) : const Color(0xFF333333),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(rankEmoji,
                style: const TextStyle(fontSize: 18),
                textAlign: TextAlign.center),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ниво ${GameService.instance.getLevelById(score.levelId)?.title ?? score.levelId}',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textLight)),
                Text(
                  '${score.completedAt.day}.${score.completedAt.month}.${score.completedAt.year}',
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          // Звезди
          Text(
            '★' * score.starsEarned + '☆' * (3 - score.starsEarned),
            style: const TextStyle(fontSize: 12, color: AppColors.gold),
          ),
          const SizedBox(width: 12),
          Text(
            '${score.score} т.',
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.gold),
          ),
        ],
      ),
    );
  }
}
