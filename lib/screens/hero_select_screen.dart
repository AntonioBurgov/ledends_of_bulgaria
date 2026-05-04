import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/hero_class.dart';
import '../providers/game_providers.dart';
import '../services/storage_service.dart';
import '../utils/app_theme.dart';

// ─── HeroSelectScreen ─────────────────────────────────────────────────────────
// Избор на клас герой с карусела
// Автор: Никола Лазаров
class HeroSelectScreen extends ConsumerStatefulWidget {
  const HeroSelectScreen({super.key});

  @override
  ConsumerState<HeroSelectScreen> createState() => _HeroSelectScreenState();
}

class _HeroSelectScreenState extends ConsumerState<HeroSelectScreen> {
  int _currentIndex = 0;
  final PageController _pageController = PageController(viewportFraction: 0.85);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectHero() {
    try {
      final hero = HeroClass.all[_currentIndex];
      ref.read(selectedHeroProvider.notifier).state = hero;
      StorageService.instance.saveSelectedHero(hero.id);
      context.go('/map');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Грешка при избор на герой: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D0020), Color(0xFF1A0040), Color(0xFF0D0A00)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 24),
              // Заглавие
              const Text('⚔  ИЗБЕРИ СВОЯ ГЕРОЙ',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.gold,
                    letterSpacing: 2,
                  )),
              const SizedBox(height: 8),
              const Text('Всеки герой притежава уникални умения',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const SizedBox(height: 24),

              // Карусела с герои
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: HeroClass.all.length,
                  onPageChanged: (i) => setState(() => _currentIndex = i),
                  itemBuilder: (context, index) {
                    final hero = HeroClass.all[index];
                    final isActive = index == _currentIndex;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _currentIndex = index);
                        _pageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: AnimatedScale(
                        scale: isActive ? 1.0 : 0.92,
                        duration: const Duration(milliseconds: 300),
                        child: _HeroCard(hero: hero, isActive: isActive),
                      ),
                    );
                  },
                ),
              ),

              // Dots индикатор
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  HeroClass.all.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _currentIndex ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _currentIndex
                          ? AppColors.gold
                          : const Color(0xFF333333),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Бутон Избери
              ElevatedButton(
                onPressed: _selectHero,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 18),
                  backgroundColor: AppColors.gold,
                ),
                child: Text(
                  'ИЗБЕРИ ${HeroClass.all[_currentIndex].name}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// Карта на герой
class _HeroCard extends StatelessWidget {
  final HeroClass hero;
  final bool isActive;

  const _HeroCard({required this.hero, required this.isActive});

  @override
  Widget build(BuildContext context) {
    final accentColor = hero.epochName.contains('Тракийска')
        ? AppColors.thraceColor
        : hero.epochName.contains('Прабългарска')
            ? AppColors.bulgarColor
            : AppColors.medievalColor;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.darkCard.withValues(alpha: 0.98), AppColors.darkBg.withValues(alpha: 0.95)],
        ),
        border: Border.all(
          color: isActive ? accentColor : const Color(0xFF333333),
          width: isActive ? 2.4 : 1.2,
        ),
        boxShadow: isActive
            ? [BoxShadow(color: accentColor.withValues(alpha: 0.35), blurRadius: 20, offset: const Offset(0, 12))]
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 14, offset: const Offset(0, 8))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Avatar
            SizedBox(
              width: 130,
              height: 130,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.4, -0.4),
                        radius: 0.9,
                        colors: [accentColor.withValues(alpha: 0.6), Colors.transparent],
                      ),
                    ),
                  ),
                  Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.2, -0.3),
                        radius: 0.9,
                        colors: [accentColor.withValues(alpha: 0.95), AppColors.darkCard],
                      ),
                      border: Border.all(color: accentColor, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.35),
                          blurRadius: 26,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(hero.emoji, style: const TextStyle(fontSize: 54)),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        hero.epochName,
                        style: const TextStyle(fontSize: 11, color: AppColors.gold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(hero.name,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textLight)),
            const SizedBox(height: 6),
            Text(
              'Клас: ${hero.epochName}',
              style: TextStyle(fontSize: 12, color: accentColor.withValues(alpha: 0.95)),
            ),
            const SizedBox(height: 14),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _TraitChip(icon: '⚡', label: 'Скорост'),
                SizedBox(width: 6),
                _TraitChip(icon: '🛡', label: 'Защита'),
                SizedBox(width: 6),
                _TraitChip(icon: '📚', label: 'Мъдрост'),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              hero.description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textMuted, height: 1.6),
            ),
            const SizedBox(height: 22),

            // Статистики
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _StatBar(label: '⚡ Скорост', stars: hero.speedStars),
                _StatBar(label: '🛡 Защита', stars: hero.defenseStars),
                _StatBar(label: '📚 Знание', stars: hero.wisdomStars),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBar extends StatelessWidget {
  final String label;
  final int stars;

  const _StatBar({required this.label, required this.stars});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
        const SizedBox(height: 4),
        Row(
          children: List.generate(
            4,
            (i) => Text(
              i < stars ? '★' : '☆',
              style: TextStyle(
                fontSize: 14,
                color: i < stars ? AppColors.gold : const Color(0xFF444444),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TraitChip extends StatelessWidget {
  final String icon;
  final String label;

  const _TraitChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF222222),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF444444)),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}
