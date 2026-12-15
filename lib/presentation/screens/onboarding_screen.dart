import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/permission_onboarding_screen.dart';

class _OnboardingFeatureItem {
  const _OnboardingFeatureItem({
    required this.icon,
    required this.label,
    required this.tintKind,
  });

  final IconData icon;
  final String label;
  final String tintKind; // 'mint' | 'periwinkle' | 'peach'
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.stepCode,
    required this.dotColor,
    required this.imageAsset,
    required this.badgeLabel,
    required this.badgeIcon,
    required this.badgeTintKind,
    required this.metaRight,
    required this.title,
    required this.subtitle,
    required this.features,
  });

  final String stepCode;
  final Color dotColor;
  final String imageAsset;
  final String badgeLabel;
  final IconData badgeIcon;
  final String badgeTintKind;
  final String metaRight;
  final String title;
  final String subtitle;
  final List<_OnboardingFeatureItem> features;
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
      stepCode: '01/03',
      dotColor: RhythmPalette.periwinkle,
      imageAsset: 'assets/images/onboarding_1.png',
      badgeLabel: 'Gentle Blocker',
      badgeIcon: Icons.shield_rounded,
      badgeTintKind: 'mint',
      metaRight: '20m Cooldown',
      title: 'Pause Doomscrolling, Gently',
      subtitle:
          'Set custom photo or video reminders that pop up automatically when you scroll too long.',
      features: [
        _OnboardingFeatureItem(
          icon: Icons.photo_library_rounded,
          label: 'Custom Media',
          tintKind: 'mint',
        ),
        _OnboardingFeatureItem(
          icon: Icons.schedule_rounded,
          label: 'Smart Limits',
          tintKind: 'periwinkle',
        ),
      ],
    ),
    _OnboardingSlideData(
      stepCode: '02/03',
      dotColor: RhythmPalette.peach,
      imageAsset: 'assets/images/onboarding_2.png',
      badgeLabel: 'Daily Streaks',
      badgeIcon: Icons.local_fire_department_rounded,
      badgeTintKind: 'peach',
      metaRight: '25:00 Sprint',
      title: 'Stay in Flow & Build Streaks',
      subtitle:
          'Lock distracting apps automatically during Pomodoro sessions and track your daily consistency.',
      features: [
        _OnboardingFeatureItem(
          icon: Icons.timer_rounded,
          label: 'Focus Timer',
          tintKind: 'peach',
        ),
        _OnboardingFeatureItem(
          icon: Icons.music_note_rounded,
          label: 'Ambient Audio',
          tintKind: 'mint',
        ),
      ],
    ),
    _OnboardingSlideData(
      stepCode: '03/03',
      dotColor: RhythmPalette.mint,
      imageAsset: 'assets/images/onboarding_3.png',
      badgeLabel: 'All-in-One Rhythm',
      badgeIcon: Icons.auto_awesome_rounded,
      badgeTintKind: 'periwinkle',
      metaRight: 'Sync & Vibe',
      title: 'Your Notes, Calendar & Vibe',
      subtitle:
          'Organize tasks, sync with Google Calendar, and customize your space in Light, Dark, or Evangelion HUD style.',
      features: [
        _OnboardingFeatureItem(
          icon: Icons.calendar_month_rounded,
          label: 'Calendar Sync',
          tintKind: 'periwinkle',
        ),
        _OnboardingFeatureItem(
          icon: Icons.palette_rounded,
          label: 'Custom Themes',
          tintKind: 'peach',
        ),
      ],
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
        builder: (_) => const PermissionOnboardingScreen(isInitialFlow: true),
      ),
    );
  }

  (Color, Color) _resolveTint(String kind, RhythmPalette p) {
    return switch (kind) {
      'mint' => (p.mintTint, p.onMintTint),
      'peach' => (p.peachTint, p.onPeachTint),
      _ => (p.periwinkleTint, p.onPeriwinkleTint),
    };
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);
    final isLastSlide = _currentPage == _slides.length - 1;
    final activeSlide = _slides[_currentPage];

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Column(
            children: [
              // Top Bar: Brand + Step Pill (left) & Skip Pill (right)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: p.surfaceContainer,
                      borderRadius: p.borderRadius(999),
                      border: p.cardBorder,
                      boxShadow: p.cardShadow,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: activeSlide.dotColor,
                            shape: p.isAnime
                                ? BoxShape.rectangle
                                : BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'LockIn',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          activeSlide.stepCode,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: p.borderRadius(999),
                    onTap: _goToPermissions,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceContainer,
                        borderRadius: p.borderRadius(999),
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
                ],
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
                    final (badgeBg, badgeFg) =
                        _resolveTint(slide.badgeTintKind, p);

                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        children: [
                          // Padded 22px Hero Illustration Card + Bottom Metadata Bar
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: p.surfaceContainer,
                              borderRadius: p.borderRadius(22),
                              border: p.cardBorder,
                              boxShadow: p.cardShadow,
                            ),
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: p.borderRadius(16),
                                  child: AspectRatio(
                                    aspectRatio: 4 / 3,
                                    child: Image.asset(
                                      slide.imageAsset,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: badgeBg,
                                          borderRadius: p.borderRadius(999),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              slide.badgeIcon,
                                              size: 14,
                                              color: badgeFg,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              slide.badgeLabel,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: badgeFg,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        slide.metaRight,
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: p.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Clean Title & Subtitle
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
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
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
                          const SizedBox(height: 18),

                          // 2-Column Feature Pill Cards Grid
                          Row(
                            children: [
                              for (int i = 0;
                                  i < slide.features.length;
                                  i++) ...[
                                Expanded(
                                  child: Builder(
                                    builder: (context) {
                                      final feat = slide.features[i];
                                      final (fBg, fFg) =
                                          _resolveTint(feat.tintKind, p);
                                      return Container(
                                        padding: const EdgeInsets.all(11),
                                        decoration: BoxDecoration(
                                          color: p.surfaceContainer,
                                          borderRadius: p.borderRadius(16),
                                          border: p.cardBorder,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                color: fBg,
                                                shape: p.isAnime
                                                    ? BoxShape.rectangle
                                                    : BoxShape.circle,
                                              ),
                                              child: Icon(
                                                feat.icon,
                                                size: 16,
                                                color: fFg,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                feat.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: p.onCanvas,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                if (i < slide.features.length - 1)
                                  const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Bottom Navigation Area
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: List.generate(_slides.length, (index) {
                        final isActive = index == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.only(right: 8),
                          width: isActive ? 28 : 10,
                          height: 10,
                          decoration: BoxDecoration(
                            borderRadius: p.borderRadius(999),
                            color: isActive
                                ? (p.isAnime
                                    ? RhythmPalette.evaOrange
                                    : RhythmPalette.periwinkle)
                                : p.borderSubtle,
                          ),
                        );
                      }),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: isLastSlide
                            ? (p.isAnime
                                ? RhythmPalette.evaGreen
                                : RhythmPalette.mint)
                            : (p.isAnime
                                ? RhythmPalette.evaOrange
                                : RhythmPalette.periwinkle),
                        foregroundColor: isLastSlide
                            ? (p.isAnime
                                ? RhythmPalette.onEvaGreen
                                : RhythmPalette.onMint)
                            : (p.isAnime
                                ? RhythmPalette.onEvaOrange
                                : RhythmPalette.onPeriwinkle),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 13,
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
