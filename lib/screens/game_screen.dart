import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import '../game/game_engine.dart';

/// Game Screen — Dark themed game area with HUD overlay.
/// Stack layout: Layer 1 (Flame GameWidget) + Layer 2 (HUD & inventory).
/// Optimized for landscape orientation.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  int _selectedUnit = -1;
  late AnimationController _hudFadeController;
  late Animation<double> _hudFadeAnimation;
  late StrategyGame _game;

  /// Mapping index kartu inventory → UnitType di game engine.
  static const List<UnitType> _unitTypes = [
    UnitType.shovel,
    UnitType.sunflower,
    UnitType.peashooter,
    UnitType.wallnut,
    UnitType.bolt,
    UnitType.star,
    UnitType.ice,
  ];

  @override
  void initState() {
    super.initState();
    _game = StrategyGame();
    _hudFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _hudFadeAnimation = CurvedAnimation(
      parent: _hudFadeController,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _hudFadeController.dispose();
    // JANGAN dispose _game.sunNotifier atau notifier lainnya di sini.
    // Hal ini menyebabkan error (layar merah ◤◢◤◢) karena UI masih 
    // mencoba membacanya saat proses pop/kembali ke menu.
    super.dispose();
  }

  /// Update selected unit di game engine.
  void _selectUnit(int index) {
    setState(() {
      if (_selectedUnit == index) {
        _selectedUnit = -1;
        _game.selectedUnit = null;
      } else {
        _selectedUnit = index;
        _game.selectedUnit = _unitTypes[index];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // Cegah tombol back (android) agar tidak langsung ke menu, 
        // tapi munculkan menu Pause saja.
        _showPauseDialog(context);
      },
      child: Scaffold(
        body: Stack(
          children: [
            // ═══════════════════════════════════════════════════
          // Layer 1: Flame Game Engine
          // ═══════════════════════════════════════════════════
          Positioned.fill(
            child: GameWidget(game: _game),
          ),

          // ═══════════════════════════════════════════════════
          // Layer 2: HUD & Overlay
          // ═══════════════════════════════════════════════════
          FadeTransition(
            opacity: _hudFadeAnimation,
            child: SafeArea(
              child: Stack(
                children: [
                  // ── Top-Left: Inventory Cards (6 unit, horizontal) ──
                  Positioned(
                    top: 1,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: const Color(0xFF0A0E17).withValues(alpha: 0.8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ValueListenableBuilder<int>(
                        valueListenable: _game.sunNotifier,
                        builder: (context, sunCount, _) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(7, (index) {
                              final cost = _UnitCard._units[index].cost;
                              final canAfford = sunCount >= cost;
                              return _UnitCard(
                                index: index,
                                isSelected: _selectedUnit == index,
                                canAfford: canAfford,
                                onTap: () => _selectUnit(index),
                              );
                            }),
                          );
                        },
                      ),
                    ),
                  ),

                  // ── Top-Right: Wave, Sun Count, Pause ──
                  Positioned(
                    top: 8,
                    right: 12,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Wave progress — reactive
                        ValueListenableBuilder<int>(
                          valueListenable: _game.waveNotifier,
                          builder: (context, wave, _) {
                            return ValueListenableBuilder<double>(
                              valueListenable: _game.waveProgressNotifier,
                              builder: (context, progress, _) {
                                return _WaveProgressChip(
                                  wave: wave,
                                  progress: progress,
                                );
                              },
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        // Sun count — reactive
                        ValueListenableBuilder<int>(
                          valueListenable: _game.sunNotifier,
                          builder: (context, sunCount, _) {
                            return _HudChip(
                              icon: Icons.wb_sunny_rounded,
                              label: '$sunCount',
                              color: const Color(0xFFFFD600),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        _HudIconButton(
                          icon: Icons.pause_rounded,
                          onTap: () => _showPauseDialog(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ═══════════════════════════════════════════════════
          // Layer 3: Game Over Overlay
          // ═══════════════════════════════════════════════════
          ValueListenableBuilder<bool>(
            valueListenable: _game.gameOverNotifier,
            builder: (context, isGameOver, _) {
              if (!isGameOver) return const SizedBox.shrink();

              return Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.8),
                  child: Center(
                    child: Container(
                      width: 320,
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        color: const Color(0xFF141C2E),
                        border: Border.all(
                          color: const Color(0xFFEF5350).withValues(alpha: 0.3),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEF5350).withValues(alpha: 0.15),
                            blurRadius: 60,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFEF5350).withValues(alpha: 0.15),
                            ),
                            child: const Icon(
                              Icons.dangerous_rounded,
                              color: Color(0xFFEF5350),
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'GAME OVER',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Zombie telah memasuki rumahmu!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 32),
                          // Restart
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(builder: (_) => const GameScreen()),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF00E676).withValues(alpha: 0.2),
                                foregroundColor: const Color(0xFF00E676),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: const Color(0xFF00E676).withValues(alpha: 0.3),
                                  ),
                                ),
                              ),
                              child: const Text(
                                'RESTART',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 3,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Quit
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: TextButton(
                              onPressed: () {
                                Navigator.pop(context); // Kembali ke menu
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white.withValues(alpha: 0.6),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'QUIT TO MENU',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 2,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ),
    );
  }

  /// Dialog pause dengan styling dark.
  void _showPauseDialog(BuildContext context) {
    _game.pauseEngine();
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (context) {
        return Center(
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: const Color(0xFF141C2E),
              border: Border.all(
                color: const Color(0xFF00E676).withValues(alpha: 0.15),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00E676).withValues(alpha: 0.05),
                  blurRadius: 40,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF00E676).withValues(alpha: 0.1),
                  ),
                  child: const Icon(
                    Icons.pause_rounded,
                    color: Color(0xFF00E676),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'GAME PAUSED',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Permainan dihentikan sementara',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 28),
                // Resume
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _game.resumeEngine();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          const Color(0xFF00E676).withValues(alpha: 0.2),
                      foregroundColor: const Color(0xFF00E676),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color:
                              const Color(0xFF00E676).withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                    child: const Text(
                      'RESUME',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 3,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Quit
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: TextButton(
                    onPressed: () {
                      _game.resumeEngine();
                      Navigator.pop(context);
                      Navigator.pop(context);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.redAccent.withValues(alpha: 0.8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'QUIT TO MENU',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Chip khusus untuk Wave dengan progres bar terpisah.
class _WaveProgressChip extends StatelessWidget {
  final int wave;
  final double progress;

  const _WaveProgressChip({
    required this.wave,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: const Color(0xFF0A0E17).withValues(alpha: 0.8),
        border: Border.all(color: const Color(0xFF69F0AE).withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF69F0AE).withValues(alpha: 0.08),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.flag_rounded, color: Color(0xFF69F0AE), size: 14),
              const SizedBox(width: 5),
              Text(
                'Wave $wave',
                style: const TextStyle(
                  color: Color(0xFF69F0AE),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: const Color(0xFF69F0AE).withValues(alpha: 0.1),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF69F0AE)),
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
          ),
        ],
      ),
    );
  }
}

/// Chip info HUD (sun, dll).
class _HudChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _HudChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: const Color(0xFF0A0E17).withValues(alpha: 0.8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol ikon HUD.
class _HudIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HudIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: const Color(0xFF0A0E17).withValues(alpha: 0.8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Icon(icon, color: Colors.white.withValues(alpha: 0.7), size: 18),
      ),
    );
  }
}

/// Kartu unit di inventory bar (6 unit, horizontal, landscape-optimized).
class _UnitCard extends StatelessWidget {
  final int index;
  final bool isSelected;
  final bool canAfford;
  final VoidCallback onTap;

  const _UnitCard({
    required this.index,
    required this.isSelected,
    required this.canAfford,
    required this.onTap,
  });

  static const List<_UnitData> _units = [
    _UnitData('Shovel', Icons.pan_tool_rounded, Colors.grey, 0),
    _UnitData('Sun', Icons.local_florist_rounded, Color(0xFFFFD600), 50),
    _UnitData('Pea', Icons.grass_rounded, Color(0xFF00E676), 100),
    _UnitData('Wall', Icons.shield_rounded, Color(0xFF8D6E63), 50),
    _UnitData('Bolt', Icons.bolt_rounded, Color(0xFF448AFF), 150),
    _UnitData('Star', Icons.auto_awesome_rounded, Color(0xFFE040FB), 200),
    _UnitData('Ice', Icons.ac_unit_rounded, Color(0xFF4DD0E1), 125),
  ];

  @override
  Widget build(BuildContext context) {
    final unit = _units[index];
    final effectiveColor = canAfford ? unit.color : unit.color.withValues(alpha: 0.3);
    final Color borderColor =
        isSelected ? effectiveColor : Colors.white.withValues(alpha: 0.08);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 56,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: isSelected
              ? effectiveColor.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: canAfford ? 0.04 : 0.02),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected && canAfford
              ? [
                  BoxShadow(
                    color: unit.color.withValues(alpha: 0.25),
                    blurRadius: 10,
                  ),
                ]
              : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(unit.icon, color: effectiveColor, size: 18),
            const SizedBox(height: 2),
            Text(
              unit.name,
              style: TextStyle(
                color: isSelected
                    ? effectiveColor
                    : Colors.white.withValues(alpha: canAfford ? 0.5 : 0.2),
                fontSize: 8,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${unit.cost}',
              style: TextStyle(
                color: canAfford
                    ? const Color(0xFFFFD600).withValues(alpha: 0.5)
                    : const Color(0xFFEF5350).withValues(alpha: 0.5),
                fontSize: 7,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Data model untuk unit card.
class _UnitData {
  final String name;
  final IconData icon;
  final Color color;
  final int cost;

  const _UnitData(this.name, this.icon, this.color, this.cost);
}
