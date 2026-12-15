import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/data/models/daily_stat_model.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class StreakGoalsScreen extends ConsumerStatefulWidget {
  const StreakGoalsScreen({super.key});

  @override
  ConsumerState<StreakGoalsScreen> createState() => _StreakGoalsScreenState();
}

class _StreakGoalsScreenState extends ConsumerState<StreakGoalsScreen> {
  StreakGoalsConfig? _draft;
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);
    final goalsAsync = ref.watch(streakGoalsProvider);
    final streakAsync = ref.watch(streakProvider);

    return Scaffold(
      backgroundColor: p.canvas,
      body: EvaCrtBackground(
        enabled: p.isAnime,
        child: SafeArea(
        child: goalsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error: $err')),
          data: (savedConfig) {
            final cfg = _draft ?? savedConfig;
            final todayStat =
                streakAsync.value?.todayStat ?? DailyStatModel.empty('');
            final met = cfg.metGoalsCount(todayStat);
            final active = cfg.activeGoalsCount;
            final isMet = cfg.isStreakMetFor(todayStat);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              children: [
                // Header
                if (p.isAnime)
                  EvaTacticalHeader(
                    telemetryPrefix: '目標設定 // DIRECTIVES',
                    title: 'Daily Streak Goals',
                    onBack: () => Navigator.of(context).pop(),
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
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Daily Streak Goals',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  color: p.onCanvas,
                                  letterSpacing: -0.25,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.local_fire_department_rounded,
                              size: 22,
                              color: RhythmPalette.peach,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                Text(
                  'Choose what counts to keep your daily streak alive.',
                  style: TextStyle(fontSize: 13, color: p.textMuted),
                ),
                const SizedBox(height: 18),

                // Streak Rule Selector Card
                RhythmCard(
                  palette: p,
                  borderRadius: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.isAnime ? '|| SYNC RULE PROTOCOL ||' : 'Streak Rule',
                        style: TextStyle(
                          fontFamily: p.isAnime ? 'monospace' : null,
                          fontSize: p.isAnime ? 13 : 15,
                          fontWeight: FontWeight.w700,
                          color: p.isAnime
                              ? RhythmPalette.evaOrange
                              : p.onCanvas,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: p.surfaceInset,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _RuleSegment(
                                label: 'Any 1 Goal (Relaxed)',
                                selected: cfg.rule == StreakGoalRule.anyOne,
                                palette: p,
                                onTap: () => setState(
                                  () => _draft = cfg.copyWith(
                                    rule: StreakGoalRule.anyOne,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: _RuleSegment(
                                label: 'All Active (Strict)',
                                selected: cfg.rule == StreakGoalRule.allActive,
                                palette: p,
                                onTap: () => setState(
                                  () => _draft = cfg.copyWith(
                                    rule: StreakGoalRule.allActive,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 1. Focus Sessions Goal
                _GoalToggleCard(
                  palette: p,
                  icon: Icons.timer_rounded,
                  iconBg: p.periwinkleTint,
                  iconFg: p.onPeriwinkleTint,
                  title: 'Focus Sessions',
                  subtitle:
                      'At least ${cfg.minFocusSessions} session${cfg.minFocusSessions > 1 ? 's' : ''} (${cfg.minFocusSessions * 25}m)',
                  enabled: cfg.enableFocusGoal,
                  onToggle: (v) => setState(
                    () => _draft = cfg.copyWith(enableFocusGoal: v),
                  ),
                  sliderValue: cfg.minFocusSessions.toDouble(),
                  sliderMin: 1,
                  sliderMax: 10,
                  sliderDivisions: 9,
                  onSliderChanged: (v) => setState(
                    () => _draft = cfg.copyWith(minFocusSessions: v.round()),
                  ),
                ),
                const SizedBox(height: 10),

                // 2. Completed Tasks Goal
                _GoalToggleCard(
                  palette: p,
                  icon: Icons.task_alt_rounded,
                  iconBg: p.mintTint,
                  iconFg: p.onMintTint,
                  title: 'Completed Tasks',
                  subtitle:
                      'At least ${cfg.minCompletedTasks} task${cfg.minCompletedTasks > 1 ? 's' : ''}',
                  enabled: cfg.enableTasksGoal,
                  onToggle: (v) => setState(
                    () => _draft = cfg.copyWith(enableTasksGoal: v),
                  ),
                  sliderValue: cfg.minCompletedTasks.toDouble(),
                  sliderMin: 1,
                  sliderMax: 15,
                  sliderDivisions: 14,
                  onSliderChanged: (v) => setState(
                    () => _draft = cfg.copyWith(minCompletedTasks: v.round()),
                  ),
                ),
                const SizedBox(height: 10),

                // 3. Social Media Cap Goal
                _GoalToggleCard(
                  palette: p,
                  icon: Icons.shield_rounded,
                  iconBg: p.peachTint,
                  iconFg: p.onPeachTint,
                  title: 'Social Media Cap',
                  subtitle: 'Under ${cfg.maxSocialMediaMinutes} min / day',
                  enabled: cfg.enableSocialCapGoal,
                  onToggle: (v) => setState(
                    () => _draft = cfg.copyWith(enableSocialCapGoal: v),
                  ),
                  sliderValue: cfg.maxSocialMediaMinutes.toDouble(),
                  sliderMin: 15,
                  sliderMax: 180,
                  sliderDivisions: 11,
                  onSliderChanged: (v) => setState(
                    () => _draft = cfg.copyWith(
                      maxSocialMediaMinutes: (v / 15).round() * 15,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // 4. Daily Steps Goal
                _GoalToggleCard(
                  palette: p,
                  icon: Icons.directions_walk_rounded,
                  iconBg: p.skyTint,
                  iconFg: p.onSkyTint,
                  title: 'Daily Steps',
                  subtitle: 'At least ${_formatNumber(cfg.minDailySteps)} steps',
                  enabled: cfg.enableStepsGoal,
                  onToggle: (v) => setState(
                    () => _draft = cfg.copyWith(enableStepsGoal: v),
                  ),
                  sliderValue: cfg.minDailySteps.toDouble(),
                  sliderMin: 2000,
                  sliderMax: 20000,
                  sliderDivisions: 18,
                  onSliderChanged: (v) => setState(
                    () => _draft = cfg.copyWith(
                      minDailySteps: (v / 1000).round() * 1000,
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Live Preview Banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isMet ? p.mintTint : p.peachTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    active == 0
                        ? 'Enable at least 1 goal to track your daily streak.'
                        : (isMet
                            ? "Today's progress: $met/$active goals met — Streak secured! ✨"
                            : "Today's progress: $met/$active goals met — Almost there!"),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isMet ? p.onMintTint : p.onPeachTint,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Save CTA
                if (p.isAnime)
                  EvaChamferButton(
                    label: 'SAVE DIRECTIVES // 承認',
                    expanded: true,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    onTap: _isSaving
                        ? null
                        : () async {
                            setState(() => _isSaving = true);
                            await ref
                                .read(streakGoalsProvider.notifier)
                                .saveConfig(cfg);
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isSaving
                          ? null
                          : () async {
                              setState(() => _isSaving = true);
                              await ref
                                  .read(streakGoalsProvider.notifier)
                                  .saveConfig(cfg);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Daily streak goals saved!'),
                                  ),
                                );
                                Navigator.of(context).pop();
                              }
                            },
                      child: const Text('Save Streak Goals'),
                    ),
                  ),
              ],
            );
          },
        ),
        ),
      ),
    );
  }

  String _formatNumber(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final posFromEnd = s.length - i;
      buf.write(s[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buf.write(',');
      }
    }
    return buf.toString();
  }
}

class _RuleSegment extends StatelessWidget {
  const _RuleSegment({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? palette.mintTint : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? palette.onMintTint : palette.textMuted,
          ),
        ),
      ),
    );
  }
}

class _GoalToggleCard extends StatelessWidget {
  const _GoalToggleCard({
    required this.palette,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onToggle,
    required this.sliderValue,
    required this.sliderMin,
    required this.sliderMax,
    required this.sliderDivisions,
    required this.onSliderChanged,
  });

  final RhythmPalette palette;
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String subtitle;
  final bool enabled;
  final ValueChanged<bool> onToggle;
  final double sliderValue;
  final double sliderMin;
  final double sliderMax;
  final int sliderDivisions;
  final ValueChanged<double> onSliderChanged;

  @override
  Widget build(BuildContext context) {
    return RhythmCard(
      palette: palette,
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
                child: Icon(icon, size: 20, color: iconFg),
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
                        fontWeight: FontWeight.w700,
                        color: palette.onCanvas,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Switch(value: enabled, onChanged: onToggle),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 6),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape:
                    const RoundSliderThumbShape(enabledThumbRadius: 7),
              ),
              child: Slider(
                value: sliderValue.clamp(sliderMin, sliderMax),
                min: sliderMin,
                max: sliderMax,
                divisions: sliderDivisions,
                onChanged: onSliderChanged,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
