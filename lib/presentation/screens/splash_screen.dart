import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/main_shell_screen.dart';
import 'package:lockinapp/presentation/screens/onboarding_screen.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _navTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    return Scaffold(
      backgroundColor: p.canvas,
      body: EvaCrtBackground(
        enabled: p.isAnime,
        child: Stack(
          children: [
            // Blurred Ambient Pastel Blobs (splash_screen/code.html)
            if (!p.isAnime) ...[
              Positioned(
                top: -80,
                left: -80,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 48, sigmaY: 48),
                  child: Container(
                    width: 256,
                    height: 256,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: RhythmPalette.mint.withValues(alpha: 0.10),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -96,
                right: -80,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 48, sigmaY: 48),
                  child: Container(
                    width: 288,
                    height: 288,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: RhythmPalette.periwinkle.withValues(alpha: 0.10),
                    ),
                  ),
                ),
              ),
            ],

            SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(height: 32),

                    // Center Logo Emblem & Title
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            borderRadius:
                                p.isAnime ? null : BorderRadius.circular(22),
                            border: Border.all(
                              color: p.isAnime
                                  ? RhythmPalette.evaOrange
                                  : p.borderSubtle,
                              width: p.isAnime ? 2.0 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.32),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            'assets/images/lockin_logo.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (p.isAnime)
                          const EvaMatisseTitle(
                            'LockIn',
                            fontSize: 32,
                            centered: true,
                          )
                        else
                          Text(
                            'LockIn',
                            style: TextStyle(
                              fontSize: 32,
                              height: 36 / 32,
                              letterSpacing: -0.5,
                              fontWeight: FontWeight.w700,
                              color: p.onCanvas,
                            ),
                          ),
                        const SizedBox(height: 4),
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

                    // Bottom Subtle Pastel Loading Dots
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _LoadingDot(
                            color: p.isAnime
                                ? RhythmPalette.evaGreen
                                : RhythmPalette.mint,
                            sharp: p.isAnime,
                          ),
                          const SizedBox(width: 8),
                          _LoadingDot(
                            color: p.isAnime
                                ? RhythmPalette.evaOrange
                                : RhythmPalette.periwinkle,
                            sharp: p.isAnime,
                          ),
                          const SizedBox(width: 8),
                          _LoadingDot(
                            color: p.isAnime
                                ? RhythmPalette.evaRed
                                : RhythmPalette.peach,
                            sharp: p.isAnime,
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
      ),
    );
  }
}

class _LoadingDot extends StatelessWidget {
  const _LoadingDot({
    required this.color,
    this.sharp = false,
  });

  final Color color;
  final bool sharp;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: sharp ? BoxShape.rectangle : BoxShape.circle,
      ),
    );
  }
}
