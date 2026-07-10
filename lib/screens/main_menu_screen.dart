import 'package:flutter/material.dart';
import 'shop_screen.dart';
import 'game_screen.dart';

/// Main Menu Screen — Premium dark theme with animated glow effects.
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _floatController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();

    // Pulsing glow untuk judul
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Floating animation untuk subtitle
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _floatAnimation = Tween<double>(begin: -6, end: 6).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0A0E17),
              Color(0xFF111B2E),
              Color(0xFF0D1520),
              Color(0xFF0A0E17),
            ],
            stops: [0.0, 0.3, 0.7, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // ── Partikel / efek dekoratif background ──
            ..._buildBackgroundOrbs(),

            // ── Konten Utama ──
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),

                  // ── Logo / Judul Game ──
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00E676)
                                  .withValues(alpha: 0.15 * _pulseAnimation.value),
                              blurRadius: 60,
                              spreadRadius: 20,
                            ),
                          ],
                        ),
                        child: ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [
                              Color(0xFF00E676),
                              Color(0xFF00BFA5),
                              Color(0xFF69F0AE),
                            ],
                          ).createShader(bounds),
                          child: const Text(
                            'THE DARK',
                            style: TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 12,
                              color: Colors.white,
                              height: 1,
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 8),

                  // ── Subtitle ──
                  AnimatedBuilder(
                    animation: _floatAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _floatAnimation.value),
                        child: Text(
                          '⚔ STRATEGY  DEFENSE ⚔',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 6,
                            color: const Color(0xFF00E676).withValues(alpha: 0.6),
                          ),
                        ),
                      );
                    },
                  ),

                  const Spacer(flex: 2),

                  // ── Tombol Play Game ──
                  _GlowButton(
                    label: 'PLAY GAME',
                    icon: Icons.play_arrow_rounded,
                    isPrimary: true,
                    onPressed: () {
                      Navigator.push(
                        context,
                        _fadeRoute(const GameScreen()),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // ── Tombol Shop ──
                  _GlowButton(
                    label: 'SHOP',
                    icon: Icons.storefront_rounded,
                    isPrimary: false,
                    onPressed: () {
                      Navigator.push(
                        context,
                        _fadeRoute(const ShopScreen()),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // ── Tombol Settings ──
                  _GlowButton(
                    label: 'SETTINGS',
                    icon: Icons.settings_rounded,
                    isPrimary: false,
                    onPressed: () {
                      // TODO: Settings screen
                    },
                  ),

                  const Spacer(flex: 3),

                  // ── Footer ──
                  Text(
                    'v1.0.0',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.2),
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Orb-orb dekoratif di background
  List<Widget> _buildBackgroundOrbs() {
    return [
      Positioned(
        top: -80,
        right: -60,
        child: Container(
          width: 250,
          height: 250,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                const Color(0xFF00E676).withValues(alpha: 0.08),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
      Positioned(
        bottom: -100,
        left: -80,
        child: Container(
          width: 300,
          height: 300,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                const Color(0xFF00BFA5).withValues(alpha: 0.06),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
      Positioned(
        top: MediaQuery.sizeOf(context).height * 0.4,
        left: MediaQuery.sizeOf(context).width * 0.5 - 100,
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF00E676)
                        .withValues(alpha: 0.04 * _pulseAnimation.value),
                    Colors.transparent,
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ];
  }

  /// Transisi halus antar layar
  PageRouteBuilder _fadeRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
      },
      transitionDuration: const Duration(milliseconds: 400),
    );
  }
}

/// Tombol dengan efek glow hijau neon.
class _GlowButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onPressed;

  const _GlowButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onPressed,
  });

  @override
  State<_GlowButton> createState() => _GlowButtonState();
}

class _GlowButtonState extends State<_GlowButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final Color accentColor =
        widget.isPrimary ? const Color(0xFF00E676) : const Color(0xFF00BFA5);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          width: 240,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: widget.isPrimary
                ? LinearGradient(
                    colors: [
                      accentColor.withValues(alpha: _isHovered ? 0.35 : 0.25),
                      accentColor.withValues(alpha: _isHovered ? 0.15 : 0.08),
                    ],
                  )
                : null,
            color: widget.isPrimary
                ? null
                : Colors.white.withValues(alpha: _isHovered ? 0.08 : 0.04),
            border: Border.all(
              color: accentColor.withValues(alpha: _isHovered ? 0.7 : 0.3),
              width: widget.isPrimary ? 1.5 : 1,
            ),
            boxShadow: [
              if (widget.isPrimary || _isHovered)
                BoxShadow(
                  color:
                      accentColor.withValues(alpha: _isHovered ? 0.25 : 0.1),
                  blurRadius: _isHovered ? 24 : 12,
                  spreadRadius: _isHovered ? 2 : 0,
                ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: accentColor, size: 22),
              const SizedBox(width: 10),
              Text(
                widget.label,
                style: TextStyle(
                  color: widget.isPrimary
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.8),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
