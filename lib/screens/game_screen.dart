import 'package:flutter/material.dart';

/// Game Screen — Dark themed game area with HUD overlay.
/// Stack layout: Layer 1 (Game Engine placeholder) + Layer 2 (HUD & inventory).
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

  @override
  void initState() {
    super.initState();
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ═══════════════════════════════════════════════════
          // Layer 1: Background / Game Engine Placeholder
          // ═══════════════════════════════════════════════════
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF1A2A1A),
                    Color(0xFF2D3A28),
                    Color(0xFF1E2B1E),
                  ],
                ),
              ),
              child: CustomPaint(
                painter: _GridPainter(),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.videogame_asset_rounded,
                        size: 48,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'GAME AREA',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 6,
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Flame Engine Placeholder',
                        style: TextStyle(
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
                    top: 8,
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(6, (index) {
                          return _UnitCard(
                            index: index,
                            isSelected: _selectedUnit == index,
                            onTap: () {
                              setState(() {
                                _selectedUnit =
                                    _selectedUnit == index ? -1 : index;
                              });
                            },
                          );
                        }),
                      ),
                    ),
                  ),

                  // ── Top-Right: Wave, Koin, Pause ──
                  Positioned(
                    top: 8,
                    right: 12,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _HudChip(
                          icon: Icons.flag_rounded,
                          label: 'Wave 1',
                          color: const Color(0xFF69F0AE),
                        ),
                        const SizedBox(width: 8),
                        _HudChip(
                          icon: Icons.monetization_on_rounded,
                          label: '500',
                          color: const Color(0xFFFFD600),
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
        ],
      ),
    );
  }

  /// Dialog pause dengan styling dark.
  void _showPauseDialog(BuildContext context) {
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
                // Pause Icon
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
                    onPressed: () => Navigator.pop(context),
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

/// Chip info HUD (wave, koin, dll).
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
  final VoidCallback onTap;

  const _UnitCard({
    required this.index,
    required this.isSelected,
    required this.onTap,
  });

  static const List<_UnitData> _units = [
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
    final Color borderColor =
        isSelected ? unit.color : Colors.white.withValues(alpha: 0.08);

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
              ? unit.color.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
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
            Icon(unit.icon, color: unit.color, size: 18),
            const SizedBox(height: 2),
            Text(
              unit.name,
              style: TextStyle(
                color: isSelected
                    ? unit.color
                    : Colors.white.withValues(alpha: 0.5),
                fontSize: 8,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${unit.cost}',
              style: TextStyle(
                color: const Color(0xFFFFD600).withValues(alpha: 0.4),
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

/// Painter untuk grid lines di area game (efek tactical).
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1;

    const spacing = 80.0;
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Data model untuk unit card.
class _UnitData {
  final String name;
  final IconData icon;
  final Color color;
  final int cost;

  const _UnitData(this.name, this.icon, this.color, this.cost);
}
