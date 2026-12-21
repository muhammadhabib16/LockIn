import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/backup_restore_screen.dart';
import 'package:lockinapp/presentation/screens/home_widgets_screen.dart';
import 'package:lockinapp/presentation/screens/permission_onboarding_screen.dart';
import 'package:lockinapp/presentation/screens/reminders_screen.dart';
import 'package:lockinapp/presentation/screens/streak_goals_screen.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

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
      body: EvaCrtBackground(
        enabled: p.isAnime,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
            children: [
              // Top Header
              if (p.isAnime)
                EvaTacticalHeader(
                  telemetryPrefix: 'MAGI-03 // 表示設定',
                  title: 'Theme & Appearance',
                  onBack: () => Navigator.of(context).pop(),
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: RhythmPalette.evaGreenTint,
                      border: Border.all(color: RhythmPalette.evaGreen),
                    ),
                    child: const Text(
                      'HUD',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: RhythmPalette.onEvaGreenTint,
                      ),
                    ),
                  ),
                )
              else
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
              const SizedBox(height: 20),

              // Section 1: Brightness Mode
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    p.isAnime ? '01 // BRIGHTNESS MODE' : 'Brightness Mode',
                    style: TextStyle(
                      fontFamily: p.isAnime ? 'monospace' : null,
                      fontSize: p.isAnime ? 12 : 15,
                      fontWeight: FontWeight.w700,
                      color: p.isAnime ? RhythmPalette.evaOrange : p.onCanvas,
                    ),
                  ),
                  if (p.isAnime)
                    const Text(
                      'CRT TERMINAL',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: RhythmPalette.evaMuted,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.surfaceContainer,
                  borderRadius: p.borderRadius(999),
                  border: p.cardBorder,
                ),
                child: Row(
                  children: [
                    _BrightnessOptionPill(
                      label: p.isAnime ? 'LIGHT' : 'Light',
                      icon: Icons.light_mode_rounded,
                      selected: themeState.themeMode == ThemeMode.light,
                      palette: p,
                      onTap: () => notifier.setThemeMode(ThemeMode.light),
                    ),
                    _BrightnessOptionPill(
                      label: p.isAnime ? 'DARK' : 'Dark',
                      icon: Icons.dark_mode_rounded,
                      selected: themeState.themeMode == ThemeMode.dark,
                      palette: p,
                      onTap: () => notifier.setThemeMode(ThemeMode.dark),
                    ),
                    _BrightnessOptionPill(
                      label: p.isAnime ? 'SYS' : 'System',
                      icon: Icons.smartphone_rounded,
                      selected: themeState.themeMode == ThemeMode.system,
                      palette: p,
                      onTap: () => notifier.setThemeMode(ThemeMode.system),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Section 2: Visual Style Pack (Soft Casual vs Evangelion HUD)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    p.isAnime ? '02 // VISUAL STYLE PACK' : 'Visual Style Pack',
                    style: TextStyle(
                      fontFamily: p.isAnime ? 'monospace' : null,
                      fontSize: p.isAnime ? 12 : 15,
                      fontWeight: FontWeight.w700,
                      color: p.isAnime ? RhythmPalette.evaOrange : p.onCanvas,
                    ),
                  ),
                  if (p.isAnime)
                    const Text(
                      'EVA-01',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: RhythmPalette.evaGreen,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  // Card 1: Soft Casual
                  Expanded(
                    child: _CasualStylePackCard(
                      selected: themeState.style == AppThemeStyle.casual,
                      palette: p,
                      onTap: () => notifier.setThemeStyle(AppThemeStyle.casual),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Card 2: Evangelion HUD
                  Expanded(
                    child: _EvangelionStylePackCard(
                      selected: themeState.style == AppThemeStyle.anime,
                      palette: p,
                      onTap: () => notifier.setThemeStyle(AppThemeStyle.anime),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Section 3: Accent Color Swatches
              RhythmCard(
                palette: p,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Accent Tint',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: p.onCanvas,
                            ),
                          ),
                          Text(
                            p.isAnime
                                ? 'NERV HUD telemetry highlights'
                                : 'Buttons & highlights',
                            style: TextStyle(fontSize: 12, color: p.textMuted),
                          ),
                        ],
                      ),
                    ),
                    if (p.isAnime)
                      Row(
                        children: [
                          _EvaSquareSwatch(
                            color: RhythmPalette.evaGreen,
                            selected:
                                themeState.accent == AppAccentPreset.mint,
                            onTap: () =>
                                notifier.setAccent(AppAccentPreset.mint),
                          ),
                          const SizedBox(width: 8),
                          _EvaSquareSwatch(
                            color: RhythmPalette.evaOrange,
                            selected:
                                themeState.accent == AppAccentPreset.peach ||
                                    themeState.accent ==
                                        AppAccentPreset.periwinkle,
                            onTap: () =>
                                notifier.setAccent(AppAccentPreset.peach),
                          ),
                          const SizedBox(width: 8),
                          _EvaSquareSwatch(
                            color: RhythmPalette.evaRed,
                            selected:
                                themeState.accent == AppAccentPreset.sakura,
                            onTap: () =>
                                notifier.setAccent(AppAccentPreset.sakura),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          for (final preset in const [
                            AppAccentPreset.mint,
                            AppAccentPreset.periwinkle,
                            AppAccentPreset.peach,
                            AppAccentPreset.sakura,
                          ])
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: GestureDetector(
                                onTap: () => notifier.setAccent(preset),
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: preset.color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: themeState.accent == preset
                                          ? p.onCanvas
                                          : p.surfaceContainer,
                                      width:
                                          themeState.accent == preset ? 2.5 : 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Section 4: Live Preview
              Text(
                p.isAnime ? '03 // LIVE HUD PREVIEW' : 'Live Preview',
                style: TextStyle(
                  fontFamily: p.isAnime ? 'monospace' : null,
                  fontSize: p.isAnime ? 12 : 15,
                  fontWeight: FontWeight.w700,
                  color: p.isAnime ? RhythmPalette.evaOrange : p.onCanvas,
                ),
              ),
              const SizedBox(height: 8),
              RhythmCard(
                palette: p,
                evaChamfer: 14,
                evaBorderColor: RhythmPalette.evaOrange,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.isAnime
                                ? Colors.transparent
                                : p.mintTint,
                            borderRadius: p.borderRadius(999),
                            border: p.isAnime
                                ? const Border(
                                    left: BorderSide(
                                      color: RhythmPalette.evaGreen,
                                      width: 2,
                                    ),
                                    right: BorderSide(
                                      color: RhythmPalette.evaGreen,
                                      width: 2,
                                    ),
                                  )
                                : null,
                          ),
                          child: Text(
                            p.isAnime
                                ? '|| MAGI SYNC ACTIVE ||'
                                : 'Focus Mode Active',
                            style: TextStyle(
                              fontFamily: p.isAnime ? 'monospace' : null,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.isAnime
                                  ? RhythmPalette.evaGreen
                                  : p.onMintTint,
                            ),
                          ),
                        ),
                        if (p.isAnime)
                          const EvaTacticalEmblem(size: 32)
                        else
                          Icon(
                            Icons.shield_rounded,
                            size: 20,
                            color: p.accent,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.surfaceInset,
                        borderRadius: p.borderRadius(14),
                        border: p.isAnime
                            ? Border.all(color: RhythmPalette.evaLine)
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: p.isAnime
                                      ? RhythmPalette.evaGreen
                                      : RhythmPalette.mint,
                                  borderRadius: p.borderRadius(6),
                                ),
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: p.isAnime
                                      ? RhythmPalette.onEvaGreen
                                      : RhythmPalette.onMint,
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
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.peachTint,
                              borderRadius: p.borderRadius(999),
                              border: p.isAnime
                                  ? Border.all(color: RhythmPalette.evaOrange)
                                  : null,
                            ),
                            child: Text(
                              p.isAnime ? 'TUGAS' : 'Tugas',
                              style: TextStyle(
                                fontFamily: p.isAnime ? 'monospace' : null,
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

              if (p.isAnime) ...[
                const SizedBox(height: 14),
                const EvaMagiDeliberationStrip(
                  compact: true,
                  casperStandby: false,
                ),
              ],
              const SizedBox(height: 18),

              // Quick System & Feature Links
              _SettingsLinkCard(
                palette: p,
                icon: Icons.notifications_active_rounded,
                iconBg: p.periwinkleTint,
                iconFg: p.onPeriwinkleTint,
                title: 'LockIn Reminders & Alerts',
                subtitle:
                    'Schedule notifications to remind you when to start focusing',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RemindersScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SettingsLinkCard(
                palette: p,
                icon: Icons.shield_rounded,
                iconBg: p.mintTint,
                iconFg: p.onMintTint,
                title: 'System Permissions',
                subtitle: perms != null
                    ? '${perms.grantedCount} of 4 Android permissions enabled'
                    : 'Manage Overlay, Usage Access, Alarm & Battery',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PermissionOnboardingScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SettingsLinkCard(
                palette: p,
                icon: Icons.local_fire_department_rounded,
                iconBg: p.peachTint,
                iconFg: p.onPeachTint,
                title: 'Daily Streak Goals',
                subtitle: 'Customize focus, tasks, social cap & steps targets',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const StreakGoalsScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SettingsLinkCard(
                palette: p,
                icon: Icons.backup_rounded,
                iconBg: p.periwinkleTint,
                iconFg: p.onPeriwinkleTint,
                title: 'Backup & Restore',
                subtitle: 'Export or restore local offline JSON backups',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const BackupRestoreScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SettingsLinkCard(
                palette: p,
                icon: Icons.widgets_rounded,
                iconBg: p.skyTint,
                iconFg: p.onSkyTint,
                title: 'Android Home Widgets',
                subtitle: 'Preview 4×2 Streak Focus & Priority Tasks widgets',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HomeWidgetsScreen(),
                  ),
                ),
              ),
            ],
          ),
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
    final activeBg =
        palette.isAnime ? RhythmPalette.evaOrange : RhythmPalette.periwinkle;
    final activeFg = palette.isAnime
        ? RhythmPalette.onEvaOrange
        : RhythmPalette.onPeriwinkle;

    return Expanded(
      child: InkWell(
        borderRadius: palette.borderRadius(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.transparent,
            borderRadius: palette.borderRadius(999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? activeFg : palette.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontFamily: palette.isAnime ? 'monospace' : null,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? activeFg : palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CasualStylePackCard extends StatelessWidget {
  const _CasualStylePackCard({
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final bool selected;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: palette.borderRadius(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.surfaceContainer,
          borderRadius: palette.borderRadius(16),
          border: Border.all(
            color: selected ? RhythmPalette.periwinkle : palette.borderSubtle,
            width: selected ? 2.0 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: palette.surfaceInset,
                borderRadius: BorderRadius.circular(12),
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
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: palette.surfaceContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: RhythmPalette.mint,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 40,
                          height: 6,
                          decoration: BoxDecoration(
                            color: palette.borderSubtle,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Soft Casual',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: palette.onCanvas,
              ),
            ),
            Text(
              'Clean & Airy',
              style: TextStyle(fontSize: 12, color: palette.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _EvangelionStylePackCard extends StatelessWidget {
  const _EvangelionStylePackCard({
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final bool selected;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: RhythmPalette.evaCanvas,
            border: Border.all(
              color: RhythmPalette.evaOrange.withValues(alpha: 0.75),
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 40,
                    height: 9,
                    color: RhythmPalette.evaOrange,
                  ),
                  Text(
                    selected ? 'ON' : 'HUD',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: RhythmPalette.evaGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: RhythmPalette.evaCard,
                  border: Border.all(color: RhythmPalette.evaLine),
                ),
                child: Row(
                  children: [
                    const EvaTacticalEmblem(size: 20),
                    const SizedBox(width: 6),
                    Container(
                      width: 36,
                      height: 6,
                      color: RhythmPalette.evaGreen,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Evangelion HUD',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color:
                selected ? RhythmPalette.evaOrange : palette.onCanvas,
          ),
        ),
        Text(
          'Sharp & Tactical',
          style: TextStyle(fontSize: 12, color: palette.textMuted),
        ),
      ],
    );

    if (selected) {
      return EvaChamferBox(
        cut: 10,
        borderColor: RhythmPalette.evaOrange,
        backgroundColor: palette.surfaceContainer,
        padding: const EdgeInsets.all(12),
        onTap: onTap,
        child: body,
      );
    }

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.surfaceContainer,
          border: Border.all(color: RhythmPalette.peach, width: 1.5),
        ),
        child: body,
      ),
    );
  }
}

class _EvaSquareSwatch extends StatelessWidget {
  const _EvaSquareSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          border: Border.all(
            color: selected
                ? RhythmPalette.evaOnCanvas
                : RhythmPalette.evaCanvas,
            width: selected ? 2.2 : 1.0,
          ),
        ),
      ),
    );
  }
}

class _SettingsLinkCard extends StatelessWidget {
  const _SettingsLinkCard({
    required this.palette,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final RhythmPalette palette;
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return RhythmCard(
      palette: palette,
      evaLeftAccent: iconFg,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              shape: palette.isAnime ? BoxShape.rectangle : BoxShape.circle,
            ),
            child: Icon(icon, size: 19, color: iconFg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: palette.onCanvas,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: palette.textMuted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: palette.textMuted),
        ],
      ),
    );
  }
}
