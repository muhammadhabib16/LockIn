import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/pomodoro_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/widgets/circular_timer.dart';

class PomodoroScreen extends ConsumerWidget {
  const PomodoroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    final pomodoro = ref.watch(pomodoroProvider);
    final notifier = ref.read(pomodoroProvider.notifier);
    final streakSummary = ref.watch(streakProvider).value;

    final todayFocusMins = streakSummary?.todayStat.totalFocusMinutes ?? 0;
    final cycleInSet = (pomodoro.completedCycles % 4) + 1;

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 132).clamp(0.0, double.infinity),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
            // Top Mode Selector + Gentle Blocker Badge
            Column(
              children: [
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
                      _ModeTabButton(
                        label: 'Focus (${pomodoro.focusMinutes}m)',
                        selected: pomodoro.phase == PomodoroPhase.focus,
                        palette: p,
                        onTap: () => notifier.selectPhase(PomodoroPhase.focus),
                      ),
                      _ModeTabButton(
                        label: 'Short (${pomodoro.shortBreakMinutes}m)',
                        selected: pomodoro.phase == PomodoroPhase.shortBreak,
                        palette: p,
                        onTap: () =>
                            notifier.selectPhase(PomodoroPhase.shortBreak),
                      ),
                      _ModeTabButton(
                        label: 'Long (${pomodoro.longBreakMinutes}m)',
                        selected: pomodoro.phase == PomodoroPhase.longBreak,
                        palette: p,
                        onTap: () =>
                            notifier.selectPhase(PomodoroPhase.longBreak),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.isAnime ? p.sakuraTint : p.coralTint,
                    borderRadius: BorderRadius.circular(999),
                    border: p.isAnime
                        ? Border.all(color: p.inkOutline, width: 1.5)
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        pomodoro.isStrictBlockActive
                            ? Icons.lock_rounded
                            : Icons.lock_outline_rounded,
                        size: 15,
                        color: p.isAnime ? p.onSakuraTint : p.onCoralTint,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        pomodoro.phase == PomodoroPhase.focus
                            ? 'Social Media Paused While Focusing'
                            : 'Break Time • Blocker Relaxed',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.isAnime ? p.onSakuraTint : p.onCoralTint,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Center Focal Point
            CircularTimer(
              progress: pomodoro.progress,
              timeText: pomodoro.formattedRemaining,
              tagText: pomodoro.sessionLabel,
              palette: p,
              onTapTag: () => _showEditTagDialog(context, ref, pomodoro),
              onTapTime: pomodoro.isRunning
                  ? null
                  : () => _showSettingsAndHistorySheet(
                        context,
                        ref,
                        pomodoro,
                        p,
                      ),
            ),

            // Controls & Bottom Summary
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _RoundControlButton(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Reset timer',
                      palette: p,
                      onTap: notifier.reset,
                    ),
                    const SizedBox(width: 20),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap:
                          pomodoro.isRunning ? notifier.pause : notifier.start,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 156),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: RhythmPalette.periwinkle,
                          borderRadius: BorderRadius.circular(999),
                          border: p.isAnime
                              ? Border.all(color: p.inkOutline, width: 2)
                              : null,
                          boxShadow: p.cardShadow,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              pomodoro.isRunning
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: RhythmPalette.onPeriwinkle,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              pomodoro.isRunning ? 'Pause' : 'Start Focus',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: RhythmPalette.onPeriwinkle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    _RoundControlButton(
                      icon: Icons.tune_rounded,
                      tooltip: 'Customize timer & history',
                      palette: p,
                      onTap: () => _showSettingsAndHistorySheet(
                        context,
                        ref,
                        pomodoro,
                        p,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Session $cycleInSet of 4 • $todayFocusMins mins focused today ✨',
                  style: TextStyle(
                    fontSize: 12,
                    color: p.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
        },
      ),
    );
  }

  Future<void> _showEditTagDialog(
    BuildContext context,
    WidgetRef ref,
    PomodoroState current,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _FocusTagDialog(
        initialLabel: current.sessionLabel,
        onSave: (label) =>
            ref.read(pomodoroProvider.notifier).setSessionLabel(label),
      ),
    );
  }

  Future<void> _showSettingsAndHistorySheet(
    BuildContext context,
    WidgetRef ref,
    PomodoroState current,
    RhythmPalette p,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _PomodoroCustomizeSheet(
        current: current,
        palette: p,
      ),
    );
  }
}

class _FocusTagDialog extends StatefulWidget {
  const _FocusTagDialog({
    required this.initialLabel,
    required this.onSave,
  });

  final String initialLabel;
  final ValueChanged<String> onSave;

  @override
  State<_FocusTagDialog> createState() => _FocusTagDialogState();
}

class _FocusTagDialogState extends State<_FocusTagDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialLabel);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Focus Tag'),
      content: TextField(
        controller: _controller,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        decoration: const InputDecoration(
          hintText: 'e.g. Deep Coding, Study, Writing',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            FocusScope.of(context).unfocus();
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _save() {
    FocusScope.of(context).unfocus();
    widget.onSave(_controller.text.trim());
    Navigator.of(context).pop();
  }
}

class _PomodoroCustomizeSheet extends ConsumerStatefulWidget {
  const _PomodoroCustomizeSheet({
    required this.current,
    required this.palette,
  });

  final PomodoroState current;
  final RhythmPalette palette;

  @override
  ConsumerState<_PomodoroCustomizeSheet> createState() =>
      _PomodoroCustomizeSheetState();
}

class _PomodoroCustomizeSheetState
    extends ConsumerState<_PomodoroCustomizeSheet> {
  late int _focusMin;
  late int _shortMin;
  late int _longMin;

  @override
  void initState() {
    super.initState();
    _focusMin = widget.current.focusMinutes;
    _shortMin = widget.current.shortBreakMinutes;
    _longMin = widget.current.longBreakMinutes;
  }

  void _applyPreset(int focus, int shortB, int longB) {
    setState(() {
      _focusMin = focus;
      _shortMin = shortB;
      _longMin = longB;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final sessionsAsync = ref.watch(recentFocusSessionsProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.borderSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Customize Timer',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: p.onCanvas,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    ref.read(pomodoroProvider.notifier).skipPhase();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.skip_next_rounded, size: 18),
                  label: const Text('Skip Phase'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Quick Presets
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PresetPill(
                  label: 'Classic 25/5',
                  selected: _focusMin == 25 && _shortMin == 5 && _longMin == 15,
                  palette: p,
                  onTap: () => _applyPreset(25, 5, 15),
                ),
                _PresetPill(
                  label: 'Deep 50/10',
                  selected: _focusMin == 50 && _shortMin == 10 && _longMin == 20,
                  palette: p,
                  onTap: () => _applyPreset(50, 10, 20),
                ),
                _PresetPill(
                  label: 'Sprint 15/3',
                  selected: _focusMin == 15 && _shortMin == 3 && _longMin == 10,
                  palette: p,
                  onTap: () => _applyPreset(15, 3, 10),
                ),
                _PresetPill(
                  label: 'Ultra 90/15',
                  selected: _focusMin == 90 && _shortMin == 15 && _longMin == 30,
                  palette: p,
                  onTap: () => _applyPreset(90, 15, 30),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Custom Sliders + Stepper (- / +)
            _DurationSlider(
              label: 'Focus Duration',
              minutes: _focusMin,
              min: 1,
              max: 180,
              palette: p,
              onChanged: (v) => setState(() => _focusMin = v),
            ),
            _DurationSlider(
              label: 'Short Break',
              minutes: _shortMin,
              min: 1,
              max: 60,
              palette: p,
              onChanged: (v) => setState(() => _shortMin = v),
            ),
            _DurationSlider(
              label: 'Long Break',
              minutes: _longMin,
              min: 1,
              max: 90,
              palette: p,
              onChanged: (v) => setState(() => _longMin = v),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: RhythmPalette.periwinkle,
                  foregroundColor: RhythmPalette.onPeriwinkle,
                ),
                onPressed: () async {
                  await ref.read(pomodoroProvider.notifier).updateDurations(
                        focusMinutes: _focusMin,
                        shortBreakMinutes: _shortMin,
                        longBreakMinutes: _longMin,
                      );
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                child: const Text('Apply Custom Timer'),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Recent Focus Sessions',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: p.onCanvas,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 130,
              child: sessionsAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
                data: (sessions) {
                  if (sessions.isEmpty) {
                    return Center(
                      child: Text(
                        'No completed focus sessions yet.',
                        style: TextStyle(color: p.textMuted),
                      ),
                    );
                  }
                  return ListView.builder(
                    itemCount: sessions.length,
                    itemBuilder: (context, idx) {
                      final s = sessions[idx];
                      final dt = s.completedDateTime;
                      final timeStr =
                          '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} '
                          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.check_circle_rounded,
                          color: RhythmPalette.mint,
                          size: 20,
                        ),
                        title: Text(
                          s.label.isEmpty
                              ? 'Focus (${s.durationMinutes}m)'
                              : '${s.label} (${s.durationMinutes}m)',
                        ),
                        trailing: Text(
                          timeStr,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textMuted,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetPill extends StatelessWidget {
  const _PresetPill({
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? RhythmPalette.periwinkle : palette.surfaceInset,
          borderRadius: BorderRadius.circular(999),
          border: palette.isAnime
              ? Border.all(color: palette.inkOutline, width: 1.4)
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? RhythmPalette.onPeriwinkle : palette.onCanvas,
          ),
        ),
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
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
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? RhythmPalette.periwinkle : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: selected && palette.isAnime
                ? Border.all(color: palette.inkOutline, width: 1.4)
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected
                  ? RhythmPalette.onPeriwinkle
                  : palette.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundControlButton extends StatelessWidget {
  const _RoundControlButton({
    required this.icon,
    required this.tooltip,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: palette.surfaceContainer,
            shape: BoxShape.circle,
            border: palette.cardBorder,
            boxShadow: palette.cardShadow,
          ),
          child: Icon(icon, color: palette.onCanvas, size: 22),
        ),
      ),
    );
  }
}

class _DurationSlider extends StatelessWidget {
  const _DurationSlider({
    required this.label,
    required this.minutes,
    required this.min,
    required this.max,
    required this.palette,
    required this.onChanged,
  });

  final String label;
  final int minutes;
  final int min;
  final int max;
  final RhythmPalette palette;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.onCanvas,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: minutes > min ? () => onChanged(minutes - 1) : null,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: palette.surfaceInset,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.remove_rounded,
                      size: 16,
                      color: palette.onCanvas,
                    ),
                  ),
                ),
                SizedBox(
                  width: 64,
                  child: Text(
                    '$minutes min',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.onCanvas,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: minutes < max ? () => onChanged(minutes + 1) : null,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: palette.surfaceInset,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      size: 16,
                      color: palette.onCanvas,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        Slider(
          value: minutes.toDouble().clamp(min.toDouble(), max.toDouble()),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          onChanged: (v) => onChanged(v.round()),
        ),
      ],
    );
  }
}
