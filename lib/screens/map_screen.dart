import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/epoch.dart';
import '../models/level_model.dart';
import '../providers/game_providers.dart';
import '../utils/app_theme.dart';
import '../widgets/map_painter.dart';

// ─── MapScreen ───────────────────────────────────────────────────────────────
// Главният игрови екран – 2D карта с епохи, нива и анимиран герой
// Автор: Антонио Бургов (MapPainter + анимация) / Никола Лазаров (UI обвивка)
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with TickerProviderStateMixin {
  int _currentTab = 0;

  // Фиксиран размер на картата (3:2 – съотношение на map.jpg)
  static const Size _mapSize = Size(1200, 800);

  // Позиции поставени ръчно върху флаговете в map.jpg
  static const List<Offset> _defaultNodePositions = [
    Offset(0.129, 0.322),
    Offset(0.151, 0.551),
    Offset(0.267, 0.460),
    Offset(0.401, 0.619),
    Offset(0.532, 0.736),
    Offset(0.522, 0.586),
    Offset(0.475, 0.417),
    Offset(0.594, 0.203),
    Offset(0.773, 0.219),
    Offset(0.833, 0.505),
    Offset(0.730, 0.716),
    Offset(0.867, 0.657),
  ];

  static const List<Offset> _nodePositions = _defaultNodePositions;

  late AnimationController _heroController;
  late Animation<Offset> _heroAnimation;
  int _heroNodeIndex = 0;
  late TransformationController _transformationController;
  bool _transformInitialized = false;

  // Pulse animation for the next unlocked node
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  bool _legendExpanded = true;

  @override
  void initState() {
    super.initState();
    _heroController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _heroAnimation = AlwaysStoppedAnimation(_nodePositions[0]);

    _transformationController = TransformationController();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_transformInitialized) {
      final size = MediaQuery.of(context).size;
      final scale = max(size.width / _mapSize.width, size.height / _mapSize.height);
      final tx = (size.width - _mapSize.width * scale) / 2;
      final ty = (size.height - _mapSize.height * scale) / 2;
      final m = Matrix4.identity();
      m.setEntry(0, 0, scale);
      m.setEntry(1, 1, scale);
      m.setEntry(0, 3, tx);
      m.setEntry(1, 3, ty);
      _transformationController.value = m;
      _transformInitialized = true;
    }
  }

  @override
  void dispose() {
    _heroController.dispose();
    _transformationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // Анимира героя към следващия нод след верен отговор
  void _animateHeroTo(int targetIndex) {
    if (targetIndex >= _nodePositions.length) return;
    final start = _nodePositions[_heroNodeIndex];
    final end   = _nodePositions[targetIndex];

    _heroAnimation = Tween<Offset>(begin: start, end: end).animate(
      CurvedAnimation(parent: _heroController, curve: Curves.easeInOut),
    );
    _heroController.forward(from: 0).then((_) {
      setState(() => _heroNodeIndex = targetIndex);
    });
  }

  @override
  Widget build(BuildContext context) {
    final epochsAsync = ref.watch(epochsProvider);
    final hero = ref.watch(selectedHeroProvider);

    return Scaffold(
      body: epochsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
        error: (e, _) => Center(
          child: Text('Грешка: $e', style: const TextStyle(color: AppColors.red)),
        ),
        data: (epochs) => Stack(
          children: [
            // ── Фиксиран фон (вижда се при движение на картата) ───────
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 1.2,
                    colors: [
                      Color(0xFF2A3A2A),
                      Color(0xFF1A2A1A),
                      Color(0xFF111A11),
                    ],
                  ),
                ),
              ),
            ),

            // ── Карта с нодове ────────────────────────────────────────
            Positioned.fill(
              child: InteractiveViewer(
                transformationController: _transformationController,
                constrained: false,
                boundaryMargin: EdgeInsets.zero,
                minScale: 0.5,
                maxScale: 4.0,
                child: SizedBox(
                  width: _mapSize.width,
                  height: _mapSize.height,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildBackground(),
                      // Path + hero
                      AnimatedBuilder(
                        animation: _heroController,
                        builder: (_, __) => CustomPaint(
                          painter: MapPainter(
                            epochs: epochs,
                            nodePositions: _nodePositions,
                            heroPosition: _heroAnimation.value,
                            heroEmoji: hero?.emoji ?? '🏹',
                          ),
                        ),
                      ),
                      // Draggable level nodes
                      ..._buildDraggableNodes(epochs),
                    ],
                  ),
                ),
              ),
            ),

            // ── Header ────────────────────────────────────────────────
            Positioned(
              top: 0, left: 0, right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Hero pill (left)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(hero?.emoji ?? '🏹',
                                style: const TextStyle(fontSize: 20)),
                            const SizedBox(width: 6),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(ref.watch(usernameProvider),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textLight)),
                                Text(hero?.epochName ?? '',
                                    style: const TextStyle(
                                        fontSize: 10, color: AppColors.textMuted)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Score pill (right)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('⭐ ${ref.watch(totalScoreProvider)} т.',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.gold)),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Map legend ─────────────────────────────────────────────
            Positioned(
              left: 16,
              right: 16,
              bottom: 92,
              child: _buildMapLegend(epochs),
            ),

            // ── Bottom Navigation ─────────────────────────────────────
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: _buildBottomNav(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapLegend(List<Epoch> epochs) {
    final allLevels = epochs.expand((e) => e.levels).toList();
    final completed = allLevels.where((l) => l.isCompleted).length;
    final unlocked = allLevels.where((l) => l.isUnlocked && !l.isCompleted).length;
    final locked = allLevels.where((l) => !l.isUnlocked).length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Toggle row — always visible
          GestureDetector(
            onTap: () => setState(() => _legendExpanded = !_legendExpanded),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Прогрес: $completed / ${allLevels.length}',
                    style: const TextStyle(color: AppColors.textLight, fontSize: 12),
                  ),
                ),
                Text(
                  '🔓 $unlocked   🔒 $locked',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                const SizedBox(width: 8),
                Icon(
                  _legendExpanded ? Icons.expand_more : Icons.expand_less,
                  color: AppColors.textMuted,
                  size: 18,
                ),
              ],
            ),
          ),
          // Collapsible chips
          if (_legendExpanded) ...[
            const SizedBox(height: 10),
            Wrap(
              runSpacing: 8,
              spacing: 8,
              children: [
                _legendChip('Завършено', AppColors.green, '✓'),
                _legendChip('Отключено', AppColors.gold, '⭐'),
                _legendChip('Заключено', const Color(0xFF444444), '🔒'),
                _legendChip('Тракия', AppColors.thraceColor, '🏺'),
                _legendChip('Прабългарска', AppColors.bulgarColor, '🐴'),
                _legendChip('Средновековие', AppColors.medievalColor, '🏰'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _legendChip(String label, Color color, String icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: TextStyle(fontSize: 12, color: color)),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textLight)),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Image.asset(
      'assets/images/map.jpg',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      color: Colors.black87,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavTab(
              icon: '🗺',
              label: 'Карта',
              isActive: _currentTab == 0,
              onTap: () => setState(() => _currentTab = 0),
            ),
            _NavTab(
              icon: '🏆',
              label: 'Класация',
              isActive: _currentTab == 1,
              onTap: () {
                setState(() => _currentTab = 1);
                context.push('/leaderboard');
              },
            ),
            _NavTab(
              icon: '👤',
              label: 'Профил',
              isActive: _currentTab == 2,
              onTap: () {
                setState(() => _currentTab = 2);
                context.push('/profile');
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Draggable level node widgets ─────────────────────────────────────────
  List<Widget> _buildDraggableNodes(List<Epoch> epochs) {
    final allLevels = epochs.expand((e) => e.levels).toList();
    const r = 30.0;

    // Find the first unlocked-but-not-completed node index (for pulse)
    final nextIndex = allLevels.indexWhere((l) => l.isUnlocked && !l.isCompleted);

    return List.generate(
      _nodePositions.length < allLevels.length
          ? _nodePositions.length
          : allLevels.length,
      (i) {
        final LevelModel level = allLevels[i];
        final nx = _nodePositions[i].dx;
        final ny = _nodePositions[i].dy;
        final isPulse = i == nextIndex;

        Widget node = GestureDetector(
          onTap: level.isUnlocked
              ? () => _showLevelPreview(level, i)
              : null,
          child: _buildNodeWidget(level, i + 1),
        );

        if (isPulse) {
          node = AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (_, child) => Transform.scale(
              scale: _pulseAnimation.value,
              child: child,
            ),
            child: node,
          );
        }

        return Positioned(
          left: nx * _mapSize.width - r,
          top:  ny * _mapSize.height - r,
          width: r * 2,
          height: r * 2,
          child: node,
        );
      },
    );
  }

  void _showLevelPreview(LevelModel level, int nodeIndex) {
    final starsEarned = level.starsEarned;
    final questionCount = level.questions.length;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1A1A2E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: Color(0xFF333355), width: 1)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF444466),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),

            // Monument emoji + title
            Text(level.monument, style: const TextStyle(fontSize: 48)),
            const SizedBox(height: 8),
            Text(
              level.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.gold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // Stats row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _previewStat('❓', '$questionCount', 'въпроса'),
                _previewStat(
                  '⭐',
                  '${'★' * starsEarned}${'☆' * (3 - starsEarned)}',
                  'звезди',
                ),
                _previewStat('🏆', starsEarned > 0 ? '$starsEarned ⭐' : '—', 'рекорд'),
              ],
            ),
            const SizedBox(height: 24),

            // Start button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  context.push('/question/${level.id}')
                      .then((_) => _animateHeroTo(nodeIndex));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  '⚔️  ЗАПОЧНИ',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _previewStat(String icon, String value, String label) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textLight)),
        Text(label,
            style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _buildNodeWidget(LevelModel level, int num) {
    final isCompleted = level.isCompleted;
    final isUnlocked  = level.isUnlocked;

    final bgColor = isCompleted
        ? const Color(0xFF388E3C)
        : isUnlocked
            ? const Color(0xFFFF6F00)
            : const Color(0xFF455A64);

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
        border: Border.all(color: Colors.white.withValues(alpha: 0.75), width: 3),
        boxShadow: [
          BoxShadow(color: bgColor.withValues(alpha: 0.6), blurRadius: 12, spreadRadius: 2),
          BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 8, offset: const Offset(0, 4)),
        ],
      ),
      child: Center(
        child: Text(
          isCompleted ? '✓' : isUnlocked ? '$num' : '🔒',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
            shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final String icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavTab({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isActive ? AppColors.gold : AppColors.textMuted,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
