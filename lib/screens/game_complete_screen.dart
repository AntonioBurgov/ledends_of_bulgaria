import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/game_providers.dart';
import '../utils/app_theme.dart';

class GameCompleteScreen extends ConsumerStatefulWidget {
  const GameCompleteScreen({super.key});

  @override
  ConsumerState<GameCompleteScreen> createState() => _GameCompleteScreenState();
}

class _GameCompleteScreenState extends ConsumerState<GameCompleteScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late AnimationController _scaleCtrl;
  late AnimationController _confettiCtrl;

  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  final List<_Particle> _particles = [];
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();

    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _scaleAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _scaleCtrl, curve: Curves.elasticOut),
    );

    // Spawn confetti particles
    for (int i = 0; i < 60; i++) {
      _particles.add(_Particle(rng: _rng));
    }

    Future.delayed(const Duration(milliseconds: 200), () {
      _fadeCtrl.forward();
      _scaleCtrl.forward();
      _confettiCtrl.forward();
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _scaleCtrl.dispose();
    _confettiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final epochsAsync = ref.watch(epochsProvider);
    final score = ref.watch(totalScoreProvider);
    final username = ref.watch(usernameProvider);
    final hero = ref.watch(selectedHeroProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0D0020),
              Color(0xFF1A0040),
              Color(0xFF0D1A00),
            ],
          ),
        ),
        child: Stack(
          children: [
            // ── Confetti layer ───────────────────────────────────────
            AnimatedBuilder(
              animation: _confettiCtrl,
              builder: (_, __) => CustomPaint(
                painter: _ConfettiPainter(
                  particles: _particles,
                  progress: _confettiCtrl.value,
                ),
                child: const SizedBox.expand(),
              ),
            ),

            // ── Content ──────────────────────────────────────────────
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),

                      // Trophy
                      ScaleTransition(
                        scale: _scaleAnim,
                        child: Container(
                          width: 130,
                          height: 130,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(colors: [
                              Color(0xFFFFD700),
                              Color(0xFFC8860A),
                            ]),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.gold.withValues(alpha: 0.7),
                                blurRadius: 40,
                                spreadRadius: 8,
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Text('🏆',
                                style: TextStyle(fontSize: 64)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Congratulations text
                      const Text(
                        'ПОЗДРАВЛЕНИЯ!',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: AppColors.gold,
                          letterSpacing: 3,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        username,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textLight,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Завърши всички нива на\nЛегенди на България!',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textMuted,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),

                      // Hero badge
                      if (hero != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(hero.emoji,
                                  style: const TextStyle(fontSize: 32)),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(hero.name,
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.gold)),
                                  Text(hero.epochName,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textMuted)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Score card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1A2E),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF333355)),
                        ),
                        child: Column(
                          children: [
                            const Text('Общ резултат',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textMuted)),
                            const SizedBox(height: 6),
                            Text(
                              '$score т.',
                              style: const TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w900,
                                color: AppColors.gold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            epochsAsync.when(
                              loading: () => const SizedBox.shrink(),
                              error: (_, __) => const SizedBox.shrink(),
                              data: (epochs) {
                                final allLevels =
                                    epochs.expand((e) => e.levels).toList();
                                final totalStars = allLevels.fold(
                                    0, (s, l) => s + l.starsEarned);
                                final maxStars = allLevels.length * 3;
                                return Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _StatPill('🏆', '${allLevels.length}',
                                        'нива'),
                                    _StatPill('⭐', '$totalStars/$maxStars',
                                        'звезди'),
                                    _StatPill(
                                        _rankEmoji(score),
                                        _rankLabel(score),
                                        'ранг'),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Epoch badges
                      const Text(
                        '🗺 Изминати епохи',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textLight,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _EpochBadge('🏺', 'Тракийска', AppColors.thraceColor),
                          _EpochBadge('🐴', 'Прабългарска', AppColors.bulgarColor),
                          _EpochBadge('🏯', 'Средновековна', AppColors.medievalColor),
                        ],
                      ),
                      const SizedBox(height: 36),

                      // Buttons
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => context.go('/map'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            backgroundColor: AppColors.gold,
                          ),
                          child: const Text(
                            '🗺  КЪМ КАРТАТА',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => context.go('/profile'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            foregroundColor: AppColors.textMuted,
                            side: const BorderSide(color: Color(0xFF444444)),
                          ),
                          child: const Text('👤  Виж профила',
                              style: TextStyle(fontSize: 15)),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _rankLabel(int score) {
    if (score >= 3000) return 'Цар';
    if (score >= 1500) return 'Воин';
    if (score >= 500) return 'Ученик';
    return 'Новак';
  }

  String _rankEmoji(int score) {
    if (score >= 3000) return '👑';
    if (score >= 1500) return '🥇';
    if (score >= 500) return '🥈';
    return '🥉';
  }
}

// ── Stat pill ─────────────────────────────────────────────────────────────────

class _StatPill extends StatelessWidget {
  final String icon;
  final String value;
  final String label;

  const _StatPill(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.gold)),
        Text(label,
            style:
                const TextStyle(fontSize: 10, color: AppColors.textMuted)),
      ],
    );
  }
}

// ── Epoch badge ───────────────────────────────────────────────────────────────

class _EpochBadge extends StatelessWidget {
  final String emoji;
  final String name;
  final Color color;

  const _EpochBadge(this.emoji, this.name, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 26)),
          const SizedBox(height: 4),
          Text(name,
              style: TextStyle(fontSize: 10, color: color),
              textAlign: TextAlign.center),
          const SizedBox(height: 2),
          const Text('✓ завършена',
              style: TextStyle(
                  fontSize: 9, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

// ── Confetti painter ──────────────────────────────────────────────────────────

class _Particle {
  final double x;      // 0..1 start x
  final double speed;  // fall speed multiplier
  final double size;
  final Color color;
  final double wobble; // horizontal sway
  final double phase;

  _Particle({required math.Random rng})
      : x = rng.nextDouble(),
        speed = 0.3 + rng.nextDouble() * 0.7,
        size = 5 + rng.nextDouble() * 8,
        wobble = rng.nextDouble() * 0.05,
        phase = rng.nextDouble() * math.pi * 2,
        color = _kColors[rng.nextInt(_kColors.length)];

  static const List<Color> _kColors = [
    Color(0xFFFFD700),
    Color(0xFFE040FB),
    Color(0xFF00E5FF),
    Color(0xFF69F0AE),
    Color(0xFFFF6D00),
    Color(0xFFFF4081),
  ];
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;

  const _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final t = (progress * p.speed).clamp(0.0, 1.0);
      final opacity = t < 0.7 ? 1.0 : 1.0 - ((t - 0.7) / 0.3);
      final dx = p.x * size.width +
          math.sin(t * math.pi * 6 + p.phase) * p.wobble * size.width;
      final dy = -p.size + t * (size.height + p.size * 2);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(dx, dy), width: p.size, height: p.size * 0.6),
          const Radius.circular(2),
        ),
        Paint()..color = p.color.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
