import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/game_providers.dart';
import '../utils/app_theme.dart';

// ─── HomeScreen ───────────────────────────────────────────────────────────────
// Начален екран – лого, Play бутон, Настройки
// Автор: Никола Лазаров
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = ref.watch(selectedHeroProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0A00), Color(0xFF2E1500), Color(0xFF0D0600)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── Лого ──────────────────────────────────────────────────
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.gold, width: 3),
                    color: AppColors.darkBg,
                  ),
                  child: const Center(
                    child: Text('🏰', style: TextStyle(fontSize: 54)),
                  ),
                ),
                const SizedBox(height: 24),

                // ── Заглавие ─────────────────────────────────────────────
                const Text(
                  'ЛЕГЕНДИ НА',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                    letterSpacing: 4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Text(
                  'БЪЛГАРИЯ',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: AppColors.gold,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Образователна RPG игра',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
                const SizedBox(height: 48),

                // ── Play бутон ───────────────────────────────────────────
                ElevatedButton(
                  onPressed: () {
                    try {
                      // Ако няма избран герой → към Hero Select
                      if (hero == null) {
                        context.go('/hero');
                      } else {
                        context.go('/map');
                      }
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Грешка: $e')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('⚔  ', style: TextStyle(fontSize: 18)),
                      Text(
                        hero == null ? 'ЗАПОЧНИ' : 'ПРОДЪЛЖИ',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Daily challenge ───────────────────────────────────────
                OutlinedButton(
                  onPressed: () => context.push('/daily'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE040FB),
                    side: const BorderSide(color: Color(0xFFE040FB)),
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text('☀️  Дневно предизвикателство'),
                ),
                const SizedBox(height: 8),

                // ── Настройки ─────────────────────────────────────────────
                OutlinedButton(
                  onPressed: () => _showSettingsDialog(context, ref),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textMuted,
                    side: const BorderSide(color: Color(0xFF444444)),
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text('⚙  Настройки'),
                ),

                // ── Статистика ────────────────────────────────────────────
                if (hero != null) ...[
                  const SizedBox(height: 40),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _StatBadge(
                        icon: '⭐',
                        label: 'Точки',
                        value: ref.watch(totalScoreProvider).toString(),
                      ),
                      const SizedBox(width: 24),
                      _StatBadge(
                        icon: '🏆',
                        label: 'Нива',
                        value: ref.watch(completedLevelsProvider).toString(),
                      ),
                      const SizedBox(width: 24),
                      _StatBadge(
                        icon: hero.emoji,
                        label: 'Герой',
                        value: hero.name,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSettingsDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        title: const Text('Настройки', style: TextStyle(color: AppColors.gold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SettingsRow(
              label: '🔊 Звук',
              provider: soundEnabledProvider,
              ref: ref,
            ),
            _SettingsRow(
              label: '🔔 Напомняния',
              provider: notificationsEnabledProvider,
              ref: ref,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Затвори', style: TextStyle(color: AppColors.gold)),
          ),
        ],
      ),
    );
  }
}

// Малък статистически badge
class _StatBadge extends StatelessWidget {
  final String icon;
  final String label;
  final String value;

  const _StatBadge({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.gold)),
        Text(label,
            style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final String label;
  final StateProvider<bool> provider;
  final WidgetRef ref;

  const _SettingsRow({required this.label, required this.provider, required this.ref});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textLight)),
        Switch(
          value: ref.watch(provider),
          onChanged: (val) => ref.read(provider.notifier).state = val,
          activeThumbColor: AppColors.gold,
        ),
      ],
    );
  }
}
