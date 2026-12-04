import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/permission_onboarding_screen.dart';

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.imageAsset,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
  });

  final String imageAsset;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      imageAsset: 'assets/images/onboarding_1.png',
      title: 'Pause Doomscrolling, Gently',
      subtitle:
          'Set custom photo or video reminders that pop up automatically when you scroll too long.',
      icon: Icons.spa_rounded,
      iconColor: RhythmPalette.mint,
    ),
    _OnboardingSlideData(
      imageAsset: 'assets/images/onboarding_2.png',
      title: 'Stay in Flow & Build Streaks',
      subtitle:
          'Lock distracting apps automatically during Pomodoro sessions and track your daily consistency.',
      icon: Icons.local_fire_department_rounded,
      iconColor: RhythmPalette.peach,
    ),
    _OnboardingSlideData(
      imageAsset: 'assets/images/onboarding_3.png',
      title: 'Your Notes, Calendar & Vibe',
      subtitle:
          'Organize tasks, sync with Google Calendar, and customize your space in Light, Dark, or Anime style.',
      icon: Icons.auto_awesome_rounded,
      iconColor: RhythmPalette.periwinkle,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goToPermissions() async {
    await ref.read(themeProvider.notifier).completeOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            const PermissionOnboardingScreen(isInitialFlow: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);
    final isLastSlide = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            children: [
              // Top Bar: Skip pill button
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _goToPermissions,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: p.surfaceContainer,
                      borderRadius: BorderRadius.circular(999),
                      border: p.cardBorder,
                    ),
                    child: Text(
                      'Skip',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                ),
              ),

              // Carousel Slides
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) =>
                      setState(() => _currentPage = index),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: p.surfaceContainer,
                              borderRadius: BorderRadius.circular(28),
                              border: p.cardBorder,
                              boxShadow: p.cardShadow,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: AspectRatio(
                              aspectRatio: 4 / 3,
                              child: Image.asset(
                                slide.imageAsset,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: [
                                Text(
                                  slide.title,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 22,
                                    height: 28 / 22,
                                    fontWeight: FontWeight.w700,
                                    color: p.onCanvas,
                                    letterSpacing: -0.25,
                                  ),
                                ),
                                Icon(
                                  slide.icon,
                                  size: 22,
                                  color: slide.iconColor,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              slide.subtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 20 / 14,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Bottom Navigation Area
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Animated Pill Page Indicator Dots
                    Row(
                      children: List.generate(_slides.length, (index) {
                        final isActive = index == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.only(right: 8),
                          width: isActive ? 28 : 10,
                          height: 10,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: isActive
                                ? (isLastSlide
                                    ? RhythmPalette.periwinkle
                                    : RhythmPalette.mint)
                                : p.borderSubtle,
                          ),
                        );
                      }),
                    ),

                    // Chunky Pill CTA Button
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: isLastSlide
                            ? RhythmPalette.mint
                            : RhythmPalette.periwinkle,
                        foregroundColor: isLastSlide
                            ? RhythmPalette.onMint
                            : RhythmPalette.onPeriwinkle,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        shape: StadiumBorder(
                          side: p.isAnime
                              ? BorderSide(color: p.inkOutline, width: 2)
                              : BorderSide.none,
                        ),
                      ),
                      onPressed: () {
                        if (isLastSlide) {
                          _goToPermissions();
                        } else {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      },
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(
                        isLastSlide ? "Let's Set Up" : 'Next',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
