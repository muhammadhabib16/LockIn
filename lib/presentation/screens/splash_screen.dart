import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/main_shell_screen.dart';
import 'package:lockinapp/presentation/screens/onboarding_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dotsController;
  Timer? _navTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _navTimer = Timer(const Duration(milliseconds: 1400), _tryNavigate);
  }

  void _tryNavigate() {
    if (!mounted || _navigated) return;
    final themeState = ref.read(themeProvider);
    if (!themeState.isLoaded) {
      _navTimer = Timer(const Duration(milliseconds: 150), _tryNavigate);
      return;
    }
    _navigated = true;
    final destination = themeState.hasCompletedOnboarding
        ? const MainShellScreen()
        : const OnboardingScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => destination,
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        children: [
          // Subtle Ambient Pastel Blobs
          Positioned(
            top: -80,
            left: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: RhythmPalette.mint.withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            bottom: -96,
            right: -80,
            child: Container(
              width: 290,
              height: 290,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: RhythmPalette.periwinkle.withValues(alpha: 0.12),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(height: 32),

                  // Center Logo Emblem & Title
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: p.isAnime ? p.inkOutline : p.borderSubtle,
                                width: p.isAnime ? 2.5 : 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: RhythmPalette.periwinkle
                                      .withValues(alpha: 0.24),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              'assets/images/lockin_logo.png',
                              fit: BoxFit.cover,
                            ),
                          ),
                          if (p.isAnime)
                            Positioned(
                              right: -28,
                              bottom: -8,
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: p.inkOutline, width: 2),
                                  color: p.surfaceContainer,
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/chibi_mascot.png',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'LockIn',
                        style: TextStyle(
                          fontSize: 32,
                          height: 36 / 32,
                          letterSpacing: -0.5,
                          fontWeight: FontWeight.w800,
                          color: p.onCanvas,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Protect your focus, own your day.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),

                  // Bottom Bouncing Pastel Dots
                  AnimatedBuilder(
                    animation: _dotsController,
                    builder: (context, _) {
                      final t = _dotsController.value;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _BouncingDot(
                            color: RhythmPalette.mint,
                            offsetY: -6 * (1 - (t - 0.0).abs().clamp(0.0, 1.0)),
                          ),
                          const SizedBox(width: 8),
                          _BouncingDot(
                            color: RhythmPalette.periwinkle,
                            offsetY: -6 * (1 - (t - 0.5).abs().clamp(0.0, 1.0)),
                          ),
                          const SizedBox(width: 8),
                          _BouncingDot(
                            color: RhythmPalette.peach,
                            offsetY: -6 * (1 - (t - 1.0).abs().clamp(0.0, 1.0)),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BouncingDot extends StatelessWidget {
  const _BouncingDot({
    required this.color,
    required this.offsetY,
  });

  final Color color;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, offsetY),
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
