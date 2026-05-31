import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../models/score_history.dart';
import '../providers/game_providers.dart';
import '../services/game_service.dart';
import '../services/storage_service.dart';
import '../utils/app_theme.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    Navigator.pop(context);
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (file == null) return;
      await StorageService.instance.saveProfilePhoto(file.path);
      ref.read(profilePhotoProvider.notifier).state = file.path;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Грешка: $e')),
        );
      }
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppColors.gold),
                title: const Text('Направи снимка',
                    style: TextStyle(color: AppColors.textLight)),
                onTap: () => _pickImage(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: AppColors.gold),
                title: const Text('Избери от галерията',
                    style: TextStyle(color: AppColors.textLight)),
                onTap: () => _pickImage(ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hero        = ref.watch(selectedHeroProvider);
    final score       = ref.watch(totalScoreProvider);
    final levels      = ref.watch(completedLevelsProvider);
    final username    = ref.watch(usernameProvider);
    final epochsAsync = ref.watch(epochsProvider);
    final photoPath   = ref.watch(profilePhotoProvider);

    final recentScores = StorageService.instance.getAllScores()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    final last5 = recentScores.take(5).toList();

    final rankInfo = _rankInfo(score);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF001A1A), Color(0xFF001A40)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // ── Header ─────────────────────────────────────────────
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Text('←',
                            style: TextStyle(fontSize: 22, color: AppColors.textMuted)),
                      ),
                      const Expanded(
                        child: Text('👤  ПРОФИЛ',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.gold,
                                letterSpacing: 2)),
                      ),
                      const SizedBox(width: 32),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Аватар ─────────────────────────────────────────────
                  GestureDetector(
                    onTap: _showPhotoOptions,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                                colors: [Color(0xFF4A2000), Color(0xFF8B4500)]),
                            border: Border.all(color: AppColors.gold, width: 3),
                            boxShadow: [
                              BoxShadow(
                                  color: AppColors.gold.withValues(alpha: 0.4),
                                  blurRadius: 20)
                            ],
                          ),
                          child: ClipOval(
                            child: photoPath != null
                                ? Image.file(File(photoPath),
                                    fit: BoxFit.cover,
                                    width: 90,
                                    height: 90)
                                : Center(
                                    child: Text(hero?.emoji ?? '🏹',
                                        style:
                                            const TextStyle(fontSize: 42))),
                          ),
                        ),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: const Color(0xFF001A1A), width: 2),
                          ),
                          child: const Icon(Icons.camera_alt,
                              size: 14, color: Colors.black),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Потребителско име (с редактиране) ─────────────────
                  GestureDetector(
                    onTap: () => _editUsername(username),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(username,
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textLight)),
                        const SizedBox(width: 6),
                        const Icon(Icons.edit, size: 16, color: AppColors.gold),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),

                  // ── Герой + Ранг ────────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(hero?.name ?? 'Герой',
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.gold)),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: rankInfo.$3.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: rankInfo.$3.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(rankInfo.$2,
                                style: const TextStyle(fontSize: 12)),
                            const SizedBox(width: 4),
                            Text(rankInfo.$1,
                                style: TextStyle(
                                    fontSize: 11,
                                    color: rankInfo.$3,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Статистики ──────────────────────────────────────────
                  epochsAsync.when(
                    loading: () => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _StatCard(value: '$score', label: 'Точки', emoji: '⭐'),
                        _StatCard(value: '$levels', label: 'Нива', emoji: '🏆'),
                        const _StatCard(value: '…', label: 'Звезди', emoji: '🌟'),
                      ],
                    ),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (epochs) {
                      final allLevels =
                          epochs.expand((e) => e.levels).toList();
                      final totalStars = allLevels.fold(
                          0, (sum, l) => sum + l.starsEarned);
                      final maxStars = allLevels.length * 3;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _StatCard(value: '$score', label: 'Точки', emoji: '⭐'),
                          _StatCard(value: '$levels', label: 'Нива', emoji: '🏆'),
                          _StatCard(
                              value: '$totalStars/$maxStars',
                              label: 'Звезди',
                              emoji: '🌟'),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // ── Прогрес по епохи ────────────────────────────────────
                  const _SectionTitle(title: '📜 Прогрес'),
                  const SizedBox(height: 12),
                  _EpochProgress(
                      name: 'Тракийска епоха',
                      color: AppColors.thraceColor,
                      completedLevels: levels.clamp(0, 4),
                      totalLevels: 4),
                  const SizedBox(height: 8),
                  _EpochProgress(
                      name: 'Прабългарска епоха',
                      color: AppColors.bulgarColor,
                      completedLevels: (levels - 4).clamp(0, 4),
                      totalLevels: 4),
                  const SizedBox(height: 8),
                  _EpochProgress(
                      name: 'Средновековна епоха',
                      color: AppColors.medievalColor,
                      completedLevels: (levels - 8).clamp(0, 4),
                      totalLevels: 4),
                  const SizedBox(height: 24),

                  // ── Постижения ──────────────────────────────────────────
                  const _SectionTitle(title: '🏅 Постижения'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _Badge(emoji: '🏺', label: 'Тракиец', earned: levels >= 1),
                      _Badge(emoji: '⚡', label: 'Бърз', earned: score >= 500),
                      _Badge(emoji: '💎', label: 'Перфектен', earned: levels >= 4),
                      _Badge(emoji: '🐴', label: 'Конник', earned: levels >= 5),
                      _Badge(emoji: '📚', label: 'Мъдрец', earned: levels >= 9),
                      _Badge(emoji: '👑', label: 'Цар', earned: levels >= 12),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Последни резултати ──────────────────────────────────
                  if (last5.isNotEmpty) ...[
                    const _SectionTitle(title: '📋 Последни резултати'),
                    const SizedBox(height: 12),
                    ...last5.map((s) => _ScoreHistoryRow(entry: s)),
                    const SizedBox(height: 24),
                  ],

                  // ── Смени герой ─────────────────────────────────────────
                  OutlinedButton(
                    onPressed: () {
                      try {
                        ref.read(selectedHeroProvider.notifier).state = null;
                        StorageService.instance.saveSelectedHero('');
                        context.go('/hero');
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Грешка: $e')),
                        );
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textMuted,
                      side: const BorderSide(color: Color(0xFF444444)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                    child: const Text('⚔️  Смени герой'),
                  ),
                  const SizedBox(height: 12),

                  // ── Рестарт на играта ────────────────────────────────────
                  OutlinedButton(
                    onPressed: () => _confirmRestart(context, ref),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.red,
                      side: const BorderSide(color: AppColors.red),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                    child: const Text('🔄  Рестарт на играта'),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _editUsername(String current) {
    final controller = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Промени потребителско име',
            style: TextStyle(color: AppColors.gold, fontSize: 16)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 20,
          style: const TextStyle(color: AppColors.textLight),
          decoration: const InputDecoration(
            hintText: 'Ново потребителско име',
            hintStyle: TextStyle(color: AppColors.textMuted),
            counterStyle: TextStyle(color: AppColors.textMuted),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.gold)),
            focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.gold)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отказ',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                await StorageService.instance.saveUsername(name);
                ref.read(usernameProvider.notifier).state = name;
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
            child: const Text('Запази',
                style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _confirmRestart(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Рестарт на играта',
            style: TextStyle(color: AppColors.red, fontSize: 17)),
        content: const Text(
          'Всички точки, звезди и отключени нива ще бъдат изтрити.\nТова действие е необратимо!',
          style: TextStyle(color: AppColors.textMuted, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отказ',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await StorageService.instance.resetAllProgress();
                GameService.instance.reset();
                ref.invalidate(epochsProvider);
                ref.invalidate(totalScoreProvider);
                ref.invalidate(completedLevelsProvider);
                ref.read(selectedHeroProvider.notifier).state = null;
                await StorageService.instance.saveSelectedHero('');
                if (context.mounted) context.go('/hero');
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Грешка: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Рестартирай',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // (label, emoji, color)
  (String, String, Color) _rankInfo(int score) {
    if (score >= 3000) return ('Цар', '👑', const Color(0xFFE040FB));
    if (score >= 1500) return ('Воин', '🥇', const Color(0xFFFFD700));
    if (score >= 500) return ('Ученик', '🥈', const Color(0xFFB0BEC5));
    return ('Новак', '🥉', const Color(0xFFBCAAA4));
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final String emoji;

  const _StatCard(
      {required this.value, required this.label, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 95,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF333333)),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gold)),
          Text(label,
              style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _EpochProgress extends StatelessWidget {
  final String name;
  final Color color;
  final int completedLevels;
  final int totalLevels;

  const _EpochProgress(
      {required this.name,
      required this.color,
      required this.completedLevels,
      required this.totalLevels});

  @override
  Widget build(BuildContext context) {
    final progress =
        totalLevels > 0 ? completedLevels / totalLevels : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(name,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textLight)),
            Text('$completedLevels / $totalLevels нива',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textMuted)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: const Color(0xFF333333),
            color: color,
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final String emoji;
  final String label;
  final bool earned;

  const _Badge(
      {required this.emoji, required this.label, required this.earned});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: earned ? 1.0 : 0.3,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: earned
                  ? AppColors.gold.withValues(alpha: 0.15)
                  : const Color(0xFF333333),
              border: Border.all(
                color: earned ? AppColors.gold : const Color(0xFF444444),
                width: earned ? 2 : 1,
              ),
            ),
            child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 24))),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  fontSize: 9, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _ScoreHistoryRow extends StatelessWidget {
  final ScoreHistory entry;
  const _ScoreHistoryRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final stars = entry.starsEarned;
    final date = entry.completedAt;
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF333333)),
      ),
      child: Row(
        children: [
          Text(
            '${'★' * stars}${'☆' * (3 - stars)}',
            style: const TextStyle(fontSize: 14, color: AppColors.gold),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.levelId.replaceAll('_', ' '),
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textMuted),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(dateStr,
              style: const TextStyle(
                  fontSize: 10, color: AppColors.textMuted)),
          const SizedBox(width: 8),
          Text('${entry.score} т.',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gold)),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(title,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textLight)),
    );
  }
}
