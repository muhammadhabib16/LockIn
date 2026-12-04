import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/calendar_provider.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/pomodoro_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/blocker_settings_screen.dart';
import 'package:lockinapp/presentation/screens/dashboard_screen.dart';
import 'package:lockinapp/presentation/screens/notes_screen.dart';
import 'package:lockinapp/presentation/screens/pomodoro_screen.dart';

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
      ref.read(blockerControllerProvider.notifier).refresh();
      ref.read(pomodoroProvider.notifier).syncFromClock();
      ref.read(streakProvider.notifier).refresh();
      ref.read(calendarProvider.notifier).refresh();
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
      body: Stack(
        children: [
          IndexedStack(
            index: currentTab,
            children: _pages,
          ),

          // Floating Pill Bottom Navigation Bar
          Positioned(
            left: 16,
            right: 16,
            bottom: 16 + MediaQuery.of(context).padding.bottom * 0.4,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.surfaceContainer,
                    borderRadius: BorderRadius.circular(999),
                    border: p.cardBorder,
                    boxShadow: p.isAnime
                        ? p.cardShadow
                        : [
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
                      _NavPillItem(
                        label: 'Timer',
                        icon: Icons.timer_outlined,
                        activeIcon: Icons.timer_rounded,
                        isSelected: currentTab == 1,
                        palette: p,
                        onTap: () =>
                            ref.read(mainTabProvider.notifier).setTab(1),
                      ),
                      _NavPillItem(
                        label: 'Notes',
                        icon: Icons.checklist_outlined,
                        activeIcon: Icons.checklist_rounded,
                        isSelected: currentTab == 2,
                        palette: p,
                        onTap: () =>
                            ref.read(mainTabProvider.notifier).setTab(2),
                      ),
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
    final activeBg =
        palette.isAnime ? palette.sakuraTint : palette.periwinkleTint;
    final activeFg =
        palette.isAnime ? palette.onSakuraTint : palette.onPeriwinkleTint;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                size: 20,
                color: isSelected ? activeFg : palette.textMuted,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? activeFg : palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
