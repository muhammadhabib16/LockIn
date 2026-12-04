import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/main_shell_screen.dart';

class PermissionOnboardingScreen extends ConsumerStatefulWidget {
  const PermissionOnboardingScreen({
    super.key,
    this.isInitialFlow = false,
  });

  final bool isInitialFlow;

  @override
  ConsumerState<PermissionOnboardingScreen> createState() =>
      _PermissionOnboardingScreenState();
}

class _PermissionOnboardingScreenState
    extends ConsumerState<PermissionOnboardingScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(permissionControllerProvider.notifier).refresh();
    }
  }

  void _finishSetup() {
    if (widget.isInitialFlow) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const MainShellScreen()),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final permissionAsync = ref.watch(permissionControllerProvider);
    final controller = ref.read(permissionControllerProvider.notifier);
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: permissionAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Failed to check permissions: $err'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: controller.refresh,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (perms) {
            final ready = perms.allCriticalGranted;

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (!widget.isInitialFlow)
                              _CircleIconButton(
                                icon: Icons.arrow_back_rounded,
                                palette: p,
                                onTap: () => Navigator.of(context).pop(),
                              )
                            else if (p.isAnime)
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: p.inkOutline, width: 2),
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/chibi_mascot.png',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              )
                            else
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: p.periwinkleTint,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.shield_rounded,
                                  color: p.onPeriwinkleTint,
                                  size: 24,
                                ),
                              ),
                            IconButton(
                              tooltip: 'Refresh permission status',
                              onPressed: controller.refresh,
                              icon: Icon(Icons.refresh_rounded,
                                  color: p.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              'Quick Setup',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: p.onCanvas,
                                letterSpacing: -0.25,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 20,
                              color: RhythmPalette.peach,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Enable these permissions so your focus rhythm runs smoothly in the background.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            color: p.textMuted,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // 1. Display Over Other Apps
                        _PermissionChecklistCard(
                          palette: p,
                          icon: Icons.layers_rounded,
                          iconBg: p.mintTint,
                          iconColor: p.onMintTint,
                          title: 'Display Over Other Apps',
                          subtitle: 'Shows your friendly reminder card.',
                          isGranted: perms.hasOverlay,
                          onAllow: controller.requestOverlay,
                        ),
                        const SizedBox(height: 12),

                        // 2. Accessibility Service + Android 13+ tip
                        _PermissionChecklistCard(
                          palette: p,
                          icon: Icons.accessibility_new_rounded,
                          iconBg: p.periwinkleTint,
                          iconColor: p.onPeriwinkleTint,
                          title: 'Accessibility Service',
                          subtitle: 'Detects when a watched app opens.',
                          isGranted: perms.hasAccessibility,
                          onAllow: controller.openAccessibilitySettings,
                          extraTip:
                              'Android 13+ tip: Open App Info → top-right ⋮ menu → Allow restricted settings.',
                        ),
                        const SizedBox(height: 12),

                        // 3. Exact Alarms
                        _PermissionChecklistCard(
                          palette: p,
                          icon: Icons.notifications_active_rounded,
                          iconBg: p.mintTint,
                          iconColor: p.onMintTint,
                          title: 'Exact Alarms',
                          subtitle: 'Sends Pomodoro alerts right on time.',
                          isGranted: perms.hasExactAlarm,
                          onAllow: controller.requestExactAlarm,
                        ),
                        const SizedBox(height: 12),

                        // 4. Unrestricted Battery
                        _PermissionChecklistCard(
                          palette: p,
                          icon: Icons.battery_charging_full_rounded,
                          iconBg: p.skyTint,
                          iconColor: p.onSkyTint,
                          title: 'Unrestricted Battery',
                          subtitle: 'Keeps your focus service active 24/7.',
                          isGranted: perms.isBatteryOptimizationIgnored,
                          onAllow: controller.requestIgnoreBatteryOptimization,
                        ),
                      ],
                    ),
                  ),

                  // Bottom CTA
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: ready ? p.accent : p.surfaceInset,
                        foregroundColor: ready ? p.onAccent : p.textMuted,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: p.isAnime ? p.inkOutline : p.borderSubtle,
                            width: p.isAnime ? 2 : 1,
                          ),
                        ),
                      ),
                      onPressed: _finishSetup,
                      child: Text(
                        ready
                            ? "Let's Get Started"
                            : (widget.isInitialFlow
                                ? 'Continue to App (${perms.grantedCount}/4 enabled)'
                                : 'Done'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PermissionChecklistCard extends StatelessWidget {
  const _PermissionChecklistCard({
    required this.palette,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.isGranted,
    required this.onAllow,
    this.extraTip,
  });

  final RhythmPalette palette;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isGranted;
  final VoidCallback onAllow;
  final String? extraTip;

  @override
  Widget build(BuildContext context) {
    return RhythmCard(
      palette: palette,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: palette.onCanvas,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (isGranted)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: palette.mintTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_rounded,
                          size: 14, color: palette.onMintTint),
                      const SizedBox(width: 4),
                      Text(
                        'Done',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.onMintTint,
                        ),
                      ),
                    ],
                  ),
                )
              else
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: onAllow,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: RhythmPalette.periwinkle,
                      borderRadius: BorderRadius.circular(999),
                      border: palette.isAnime
                          ? Border.all(color: palette.inkOutline, width: 1.5)
                          : null,
                    ),
                    child: const Text(
                      'Allow',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: RhythmPalette.onPeriwinkle,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (extraTip != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.peachTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: palette.onPeachTint,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      extraTip!,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: palette.onPeachTint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: palette.surfaceContainer,
          shape: BoxShape.circle,
          border: palette.cardBorder,
        ),
        child: Icon(icon, size: 20, color: palette.onCanvas),
      ),
    );
  }
}
