import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/backup_restore_screen.dart';
import 'package:lockinapp/presentation/screens/home_widgets_screen.dart';
import 'package:lockinapp/presentation/screens/permission_onboarding_screen.dart';
import 'package:lockinapp/presentation/screens/streak_goals_screen.dart';

class ThemeSettingsScreen extends ConsumerWidget {
  const ThemeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final notifier = ref.read(themeProvider.notifier);
    final perms = ref.watch(permissionControllerProvider).value;
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          children: [
            // Top Header
            Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.surfaceContainer,
                      shape: BoxShape.circle,
                      border: p.cardBorder,
                      boxShadow: p.cardShadow,
                    ),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      size: 20,
                      color: p.onCanvas,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Theme & Appearance',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: p.onCanvas,
                          letterSpacing: -0.25,
                        ),
                      ),
                      Text(
                        'Customize brightness, style pack, and accents',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Section 1: Brightness Mode
            Text(
              'Brightness Mode',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: p.onCanvas,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.surfaceContainer,
                borderRadius: BorderRadius.circular(999),
                border: p.cardBorder,
                boxShadow: p.cardShadow,
              ),
              child: Row(
                children: [
                  _BrightnessOptionPill(
                    label: 'Light',
                    icon: Icons.light_mode_rounded,
                    selected: themeState.themeMode == ThemeMode.light,
                    palette: p,
                    onTap: () => notifier.setThemeMode(ThemeMode.light),
                  ),
                  _BrightnessOptionPill(
                    label: 'Dark',
                    icon: Icons.dark_mode_rounded,
                    selected: themeState.themeMode == ThemeMode.dark,
                    palette: p,
                    onTap: () => notifier.setThemeMode(ThemeMode.dark),
                  ),
                  _BrightnessOptionPill(
                    label: 'System',
                    icon: Icons.smartphone_rounded,
                    selected: themeState.themeMode == ThemeMode.system,
                    palette: p,
                    onTap: () => notifier.setThemeMode(ThemeMode.system),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Section 2: Visual Style Pack (2 Side-by-Side Preview Cards)
            Text(
              'Visual Style Pack',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: p.onCanvas,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Card 1: Soft Casual
                Expanded(
                  child: _StylePackCard(
                    title: 'Soft Casual',
                    subtitle: 'Clean & Airy',
                    isSelected: themeState.style == AppThemeStyle.casual,
                    isAnimeStyleCard: false,
                    palette: p,
                    onTap: () => notifier.setThemeStyle(AppThemeStyle.casual),
                    miniPreview: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: p.surfaceInset,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48,
                            height: 10,
                            decoration: BoxDecoration(
                              color: RhythmPalette.periwinkle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _MiniTaskBar(
                            dotColor: RhythmPalette.mint,
                            barWidth: 52,
                            palette: p,
                          ),
                          const SizedBox(height: 6),
                          _MiniTaskBar(
                            dotColor: RhythmPalette.peach,
                            barWidth: 40,
                            palette: p,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Card 2: Anime / Cartoon
                Expanded(
                  child: _StylePackCard(
                    title: 'Anime / Cartoon',
                    subtitle: 'Playful & Expressive',
                    isSelected: themeState.style == AppThemeStyle.anime,
                    isAnimeStyleCard: true,
                    palette: p,
                    onTap: () => notifier.setThemeStyle(AppThemeStyle.anime),
                    miniPreview: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: p.sakuraTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.inkOutline, width: 2),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 44,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: RhythmPalette.sakura,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: p.inkOutline,
                                    width: 1,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.auto_awesome_rounded,
                                size: 15,
                                color: RhythmPalette.peach,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: p.surfaceContainer,
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: p.inkOutline, width: 1.2),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: p.inkOutline,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      'assets/images/chibi_mascot.png',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Container(
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: RhythmPalette.mint,
                                      borderRadius: BorderRadius.circular(999),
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
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Section 3: Accent Color Swatches
            RhythmCard(
              palette: p,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Accent Tint',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.onCanvas,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Buttons & highlights',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      _SwatchCircle(
                        preset: AppAccentPreset.mint,
                        selected: themeState.accent == AppAccentPreset.mint,
                        palette: p,
                        onTap: () => notifier.setAccent(AppAccentPreset.mint),
                      ),
                      const SizedBox(width: 8),
                      _SwatchCircle(
                        preset: AppAccentPreset.periwinkle,
                        selected:
                            themeState.accent == AppAccentPreset.periwinkle,
                        palette: p,
                        onTap: () =>
                            notifier.setAccent(AppAccentPreset.periwinkle),
                      ),
                      const SizedBox(width: 8),
                      _SwatchCircle(
                        preset: AppAccentPreset.peach,
                        selected: themeState.accent == AppAccentPreset.peach,
                        palette: p,
                        onTap: () => notifier.setAccent(AppAccentPreset.peach),
                      ),
                      const SizedBox(width: 8),
                      _SwatchCircle(
                        preset: AppAccentPreset.sakura,
                        selected: themeState.accent == AppAccentPreset.sakura,
                        palette: p,
                        onTap: () => notifier.setAccent(AppAccentPreset.sakura),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Section 4: Bottom Live Preview Box
            Text(
              'Live Preview',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: p.onCanvas,
              ),
            ),
            const SizedBox(height: 10),
            RhythmCard(
              palette: p,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: p.isAnime ? p.sakuraTint : p.periwinkleTint,
                          borderRadius: BorderRadius.circular(999),
                          border: p.isAnime
                              ? Border.all(color: p.inkOutline, width: 1.4)
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: p.isAnime
                                  ? p.onSakuraTint
                                  : p.onPeriwinkleTint,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Focus Mode Active',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.isAnime
                                    ? p.onSakuraTint
                                    : p.onPeriwinkleTint,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (p.isAnime)
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: p.inkOutline, width: 2),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/chibi_mascot.png',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.surfaceInset,
                      borderRadius: BorderRadius.circular(14),
                      border: p.isAnime
                          ? Border.all(color: p.inkOutline, width: 1.4)
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: RhythmPalette.mint,
                                borderRadius: BorderRadius.circular(6),
                                border: p.isAnime
                                    ? Border.all(color: p.inkOutline, width: 1)
                                    : null,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: RhythmPalette.onMint,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Finish UI Prototype',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: p.onCanvas,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: p.peachTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Tugas',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: p.onPeachTint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Shortcut to System Permissions Setup
            RhythmCard(
              palette: p,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PermissionOnboardingScreen(),
                  ),
                );
              },
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: p.mintTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.shield_rounded,
                      size: 19,
                      color: p.onMintTint,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'System Permissions',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                          ),
                        ),
                        Text(
                          perms != null
                              ? '${perms.grantedCount} of 4 Android permissions enabled'
                              : 'Manage Overlay, Usage Access, Alarm & Battery',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textMuted),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Daily Streak Goals
            RhythmCard(
              palette: p,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const StreakGoalsScreen(),
                  ),
                );
              },
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: p.peachTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      size: 19,
                      color: p.onPeachTint,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily Streak Goals',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                          ),
                        ),
                        Text(
                          'Customize focus, tasks, social cap & steps targets',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textMuted),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Backup & Restore
            RhythmCard(
              palette: p,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const BackupRestoreScreen(),
                  ),
                );
              },
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: p.periwinkleTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.backup_rounded,
                      size: 19,
                      color: p.onPeriwinkleTint,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Backup & Restore',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                          ),
                        ),
                        Text(
                          'Export or restore local offline JSON backups',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textMuted),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Android Home Screen Widgets Preview
            RhythmCard(
              palette: p,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HomeWidgetsScreen(),
                  ),
                );
              },
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: p.skyTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.widgets_rounded,
                      size: 19,
                      color: p.onSkyTint,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Android Home Widgets',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                          ),
                        ),
                        Text(
                          'Preview 4×2 Streak Focus & Priority Tasks widgets',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textMuted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrightnessOptionPill extends StatelessWidget {
  const _BrightnessOptionPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? RhythmPalette.periwinkle : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? RhythmPalette.onPeriwinkle
                    : palette.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? RhythmPalette.onPeriwinkle
                      : palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StylePackCard extends StatelessWidget {
  const _StylePackCard({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.isAnimeStyleCard,
    required this.palette,
    required this.miniPreview,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool isSelected;
  final bool isAnimeStyleCard;
  final RhythmPalette palette;
  final Widget miniPreview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected || isAnimeStyleCard
                    ? palette.inkOutline
                    : palette.borderSubtle,
                width: isSelected || isAnimeStyleCard ? 2.0 : 1.0,
              ),
              boxShadow: isAnimeStyleCard
                  ? [
                      BoxShadow(
                        color: const Color(0xFF2D3248).withValues(alpha: 0.16),
                        offset: const Offset(3, 3),
                        blurRadius: 0,
                      ),
                    ]
                  : palette.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                miniPreview,
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: palette.onCanvas,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: palette.textMuted),
                ),
              ],
            ),
          ),
        ),
        if (isSelected)
          Positioned(
            top: -8,
            right: -6,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: RhythmPalette.mint,
                shape: BoxShape.circle,
                border: Border.all(color: palette.inkOutline, width: 2),
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 15,
                color: RhythmPalette.onMint,
              ),
            ),
          ),
      ],
    );
  }
}

class _MiniTaskBar extends StatelessWidget {
  const _MiniTaskBar({
    required this.dotColor,
    required this.barWidth,
    required this.palette,
  });

  final Color dotColor;
  final double barWidth;
  final RhythmPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: palette.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: barWidth,
            height: 7,
            decoration: BoxDecoration(
              color: palette.borderSubtle,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwatchCircle extends StatelessWidget {
  const _SwatchCircle({
    required this.preset,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final AppAccentPreset preset;
  final bool selected;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: preset.color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? palette.inkOutline : palette.surfaceContainer,
            width: 2.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: preset.color.withValues(alpha: 0.45),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}
