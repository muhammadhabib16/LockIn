import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/core/services/notification_service.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/calendar_provider.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/pomodoro_provider.dart';
import 'package:lockinapp/presentation/providers/reminder_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/blocker_settings_screen.dart';
import 'package:lockinapp/presentation/screens/dashboard_screen.dart';
import 'package:lockinapp/presentation/screens/notes_screen.dart';
import 'package:lockinapp/presentation/screens/pomodoro_screen.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class MainTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) {
    state = index.clamp(0, 3);
  }
}

final mainTabProvider = NotifierProvider<MainTabNotifier, int>(
  MainTabNotifier.new,
);

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen>
    with WidgetsBindingObserver {
  static const List<Widget> _pages = [
    DashboardScreen(),
    PomodoroScreen(),
    NotesScreen(),
    BlockerSettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupNotifications();
    _setupWidgetDeepLinks();
  }

  void _setupWidgetDeepLinks() {
    ref.read(blockerBridgeProvider).setWidgetActionListener(_handleWidgetAction);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkPendingWidgetAction();
      }
    });
  }

  Future<void> _checkPendingWidgetAction() async {
    final action =
        await ref.read(blockerBridgeProvider).consumePendingWidgetAction();
    if (action != null && mounted) {
      _handleWidgetAction(action);
    }
  }

  void _handleWidgetAction(String action) {
    if (!mounted) return;
    switch (action) {
      case 'start_focus':
        ref.read(mainTabProvider.notifier).setTab(1);
        final pomodoro = ref.read(pomodoroProvider);
        if (!pomodoro.isRunning) {
          ref.read(pomodoroProvider.notifier).start();
        }
        break;
      case 'open_timer':
        ref.read(mainTabProvider.notifier).setTab(1);
        break;
      case 'open_notes':
        ref.read(mainTabProvider.notifier).setTab(2);
        break;
    }
  }

  Future<void> _setupNotifications() async {
    await NotificationService.instance.initialize(
      onNotificationTap: _handleNotificationPayload,
    );
    final initialPayload =
        await NotificationService.instance.getInitialNotificationPayload();
    if (mounted) {
      _handleNotificationPayload(initialPayload);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(reminderControllerProvider.notifier).resyncNotifications();
        }
      });
    }
  }

  void _handleNotificationPayload(String? payload) {
    if (!mounted) return;
    if (payload == NotificationService.payloadOpenTimer) {
      ref.read(mainTabProvider.notifier).setTab(1);
    }
  }

  @override
  void dispose() {
    ref.read(blockerBridgeProvider).setWidgetActionListener(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(permissionControllerProvider.notifier).refresh();
      ref.read(blockerControllerProvider.notifier).refresh();
      ref.read(pomodoroProvider.notifier).syncFromClock();
      ref.read(pomodoroProvider.notifier).refreshKeepAwake();
      ref.read(streakProvider.notifier).refresh();
      ref.read(calendarProvider.notifier).refresh();
      _checkPendingWidgetAction();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = ref.watch(mainTabProvider);
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    return Scaffold(
      backgroundColor: p.canvas,
      resizeToAvoidBottomInset: false,
      body: EvaCrtBackground(
        enabled: p.isAnime,
        child: Stack(
          children: [
            IndexedStack(
              index: currentTab,
              children: _pages,
            ),

            // Bottom Navigation: Floating Pill (Casual) vs Sharp Angular NERV Tactical Dock (Evangelion)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16 + MediaQuery.of(context).padding.bottom * 0.4,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 358),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: p.isAnime ? 8 : 12,
                      vertical: p.isAnime ? 6 : 8,
                    ),
                    decoration: p.isAnime
                        ? BoxDecoration(
                            color: RhythmPalette.evaCard.withValues(alpha: 0.96),
                            border: const Border(
                              top: BorderSide(
                                color: RhythmPalette.evaOrange,
                                width: 2.0,
                              ),
                              left: BorderSide(
                                color: RhythmPalette.evaOrange,
                                width: 1.5,
                              ),
                              right: BorderSide(
                                color: RhythmPalette.evaOrange,
                                width: 1.5,
                              ),
                              bottom: BorderSide(
                                color: RhythmPalette.evaOrange,
                                width: 1.5,
                              ),
                            ),
                            boxShadow: p.cardShadow,
                          )
                        : BoxDecoration(
                            color: p.surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                            border: p.cardBorder,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black
                                    .withValues(alpha: p.isDark ? 0.35 : 0.08),
                                blurRadius: 20,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                    child: Row(
                      children: [
                        _NavPillItem(
                          label: 'Home',
                          icon: Icons.home_outlined,
                          activeIcon: Icons.home_rounded,
                          isSelected: currentTab == 0,
                          palette: p,
                          onTap: () =>
                              ref.read(mainTabProvider.notifier).setTab(0),
                        ),
                        const SizedBox(width: 4),
                        _NavPillItem(
                          label: 'Timer',
                          icon: Icons.timer_outlined,
                          activeIcon: Icons.timer_rounded,
                          isSelected: currentTab == 1,
                          palette: p,
                          onTap: () =>
                              ref.read(mainTabProvider.notifier).setTab(1),
                        ),
                        const SizedBox(width: 4),
                        _NavPillItem(
                          label: 'Notes',
                          icon: Icons.checklist_outlined,
                          activeIcon: Icons.checklist_rounded,
                          isSelected: currentTab == 2,
                          palette: p,
                          onTap: () =>
                              ref.read(mainTabProvider.notifier).setTab(2),
                        ),
                        const SizedBox(width: 4),
                        _NavPillItem(
                          label: 'Blocker',
                          icon: Icons.shield_outlined,
                          activeIcon: Icons.shield_rounded,
                          isSelected: currentTab == 3,
                          palette: p,
                          onTap: () =>
                              ref.read(mainTabProvider.notifier).setTab(3),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  const _NavPillItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isEva = palette.isAnime;
    final activeBg =
        isEva ? RhythmPalette.evaOrangeTint : palette.periwinkleTint;
    final activeFg =
        isEva ? RhythmPalette.onEvaOrangeTint : palette.onPeriwinkleTint;
    final inactiveFg = isEva ? RhythmPalette.evaMuted : palette.textMuted;

    if (isEva) {
      return Expanded(
        child: EvaParallelogramBox(
          skew: 6.0,
          fillColor: isSelected ? activeBg : Colors.transparent,
          borderColor: isSelected ? RhythmPalette.evaOrange : Colors.transparent,
          tipAccentColor: isSelected ? RhythmPalette.evaGreen : null,
          borderWidth: 1.4,
          glow: isSelected,
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                size: 19,
                color: isSelected ? activeFg : inactiveFg,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? activeFg : inactiveFg,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: isSelected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                size: 19,
                color: isSelected ? activeFg : inactiveFg,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? activeFg : inactiveFg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
