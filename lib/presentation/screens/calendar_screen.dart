import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/data/models/calendar_event_model.dart';
import 'package:lockinapp/data/models/schedule_model.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/calendar_provider.dart';
import 'package:lockinapp/presentation/providers/pomodoro_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/main_shell_screen.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class _TimelineEntry {
  const _TimelineEntry({
    required this.sortMinutes,
    required this.timeLabel,
    this.event,
    this.schedule,
  });

  final int sortMinutes;
  final String timeLabel;
  final CalendarEventModel? event;
  final FocusScheduleModel? schedule;
}

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const List<String> _dayShort = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  late DateTime _selectedDate;
  late DateTime _displayedMonth;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _displayedMonth = DateTime(now.year, now.month, 1);
  }

  void _selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final monthChanged = normalized.year != _displayedMonth.year ||
        normalized.month != _displayedMonth.month;
    setState(() {
      _selectedDate = normalized;
      if (monthChanged) {
        _displayedMonth = DateTime(normalized.year, normalized.month, 1);
      }
    });
    if (monthChanged) {
      ref.read(calendarProvider.notifier).ensureMonthLoaded(normalized);
    }
  }

  void _shiftMonth(int deltaMonths) {
    final nextMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month + deltaMonths, 1);
    setState(() {
      _displayedMonth = nextMonth;
    });
    ref.read(calendarProvider.notifier).ensureMonthLoaded(nextMonth);
  }

  void _jumpToToday() {
    final now = DateTime.now();
    _selectDate(DateTime(now.year, now.month, now.day));
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    final calendarAsync = ref.watch(calendarProvider);
    final blockerCfg = ref.watch(blockerControllerProvider).value;
    final notifier = ref.read(calendarProvider.notifier);

    final monday =
        _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1));
    final weekDays =
        List.generate(7, (idx) => monday.add(Duration(days: idx)));
    final activeMonth = _isExpanded ? _displayedMonth : _selectedDate;
    final monthTitle =
        '${_monthNames[activeMonth.month - 1]} ${activeMonth.year}';

    return Scaffold(
      backgroundColor: p.canvas,
      body: EvaCrtBackground(
        enabled: p.isAnime,
        child: SafeArea(
        child: calendarAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Calendar error: $err')),
          data: (calState) {
            final entries = _buildTimelineEntries(
              selectedDate: _selectedDate,
              events: calState.eventsForDate(_selectedDate),
              schedules: blockerCfg?.schedules ?? const [],
            );

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
              children: [
                // Top Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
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
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () =>
                              setState(() => _isExpanded = !_isExpanded),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    monthTitle,
                                    style: TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700,
                                      color: p.onCanvas,
                                      letterSpacing: -0.25,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    _isExpanded
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.keyboard_arrow_down_rounded,
                                    size: 22,
                                    color: p.textMuted,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: calState.hasPermission
                                      ? p.mintTint
                                      : p.peachTint,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  calState.hasPermission
                                      ? (p.isAnime
                                          ? 'SYNCED / 同期完了'
                                          : 'Google Synced')
                                      : 'Permission Required',
                                  style: TextStyle(
                                    fontFamily: p.isAnime ? 'monospace' : null,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: calState.hasPermission
                                        ? p.onMintTint
                                        : p.onPeachTint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () =>
                              setState(() => _isExpanded = !_isExpanded),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _isExpanded
                                  ? p.periwinkleTint
                                  : p.surfaceContainer,
                              shape: BoxShape.circle,
                              border: p.cardBorder,
                              boxShadow: p.cardShadow,
                            ),
                            child: Icon(
                              _isExpanded
                                  ? Icons.unfold_less_rounded
                                  : Icons.calendar_view_month_rounded,
                              size: 20,
                              color: _isExpanded
                                  ? p.onPeriwinkleTint
                                  : p.onCanvas,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            if (!calState.hasPermission) {
                              notifier.requestPermission();
                              return;
                            }
                            if (calState.writableCalendars.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'No writable Google Calendar account found on device.',
                                  ),
                                ),
                              );
                              return;
                            }
                            _showAddEventSheet(
                              context,
                              p,
                              calState.writableCalendars,
                            );
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: RhythmPalette.periwinkle,
                              shape: BoxShape.circle,
                              border: p.isAnime
                                  ? Border.all(color: p.inkOutline, width: 2)
                                  : null,
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              size: 22,
                              color: RhythmPalette.onPeriwinkle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Expandable Calendar Card (Week Strip <-> Full Month Grid)
                RhythmCard(
                  palette: p,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _isExpanded
                        ? _buildMonthGrid(calState, p)
                        : _buildWeekStrip(weekDays, calState, p),
                  ),
                ),
                const SizedBox(height: 20),

                if (!calState.hasPermission)
                  RhythmCard(
                    palette: p,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          size: 40,
                          color: p.accent,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Connect Google Calendar',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Allow calendar access to sync your daily events alongside your Focus Blocker schedules.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: p.textMuted),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: notifier.requestPermission,
                          child: const Text('Allow Calendar Access'),
                        ),
                      ],
                    ),
                  )
                else if (entries.isEmpty)
                  RhythmCard(
                    palette: p,
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No calendar events or focus schedules on this day.',
                        style: TextStyle(fontSize: 13, color: p.textMuted),
                      ),
                    ),
                  )
                else
                  // Airy Hourly Vertical Timeline
                  Column(
                    children: entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 52,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(
                                  entry.timeLabel,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.textMuted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: entry.schedule != null
                                  ? _FocusScheduleTimelineBlock(
                                      schedule: entry.schedule!,
                                      palette: p,
                                    )
                                  : _CalendarEventTimelineBlock(
                                      event: entry.event!,
                                      palette: p,
                                      onTap: () => _showEventDetailSheet(
                                        context,
                                        p,
                                        entry.event!,
                                        calState.calendars,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
              ],
            );
          },
        ),
      ),
      ),
    );
  }

  Widget _buildWeekStrip(
    List<DateTime> weekDays,
    CalendarState calState,
    RhythmPalette p,
  ) {
    final now = DateTime.now();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (idx) {
        final d = weekDays[idx];
        final isSelected = _isSameDay(d, _selectedDate);
        final isToday = _isSameDay(d, now);
        final hasEvent = calState.hasEventsOnDate(d);

        return Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => _selectDate(d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color:
                    isSelected ? RhythmPalette.periwinkle : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                border: isSelected && p.isAnime
                    ? Border.all(color: p.inkOutline, width: 1.5)
                    : (isToday && !isSelected
                        ? Border.all(color: RhythmPalette.periwinkle, width: 1.4)
                        : null),
              ),
              child: Column(
                children: [
                  Text(
                    _dayShort[idx],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? RhythmPalette.onPeriwinkle
                          : p.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${d.day}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? RhythmPalette.onPeriwinkle
                          : p.onCanvas,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hasEvent
                          ? (isSelected
                              ? RhythmPalette.onPeriwinkle
                              : RhythmPalette.sky)
                          : Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildMonthGrid(CalendarState calState, RhythmPalette p) {
    final now = DateTime.now();
    final firstOfMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final leadingDays = firstOfMonth.weekday - 1; // Mon=1 -> 0 leading
    final daysInMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    final totalCells = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;
    final gridStart = firstOfMonth.subtract(Duration(days: leadingDays));

    return Column(
      children: [
        // Navigasi Bulan (< | Today | >)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Previous month',
              onPressed: () => _shiftMonth(-1),
              icon: Icon(Icons.chevron_left_rounded, color: p.onCanvas),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: _jumpToToday,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: p.surfaceInset,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Today',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.onCanvas,
                  ),
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Next month',
              onPressed: () => _shiftMonth(1),
              icon: Icon(Icons.chevron_right_rounded, color: p.onCanvas),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Header Hari (M T W T F S S)
        Row(
          children: _dayShort
              .map(
                (label) => Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),

        // Grid Tanggal Bulanan
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 4,
            childAspectRatio: 0.92,
          ),
          itemCount: totalCells,
          itemBuilder: (context, idx) {
            final d = gridStart.add(Duration(days: idx));
            final inMonth = d.month == _displayedMonth.month &&
                d.year == _displayedMonth.year;
            final isSelected = _isSameDay(d, _selectedDate);
            final isToday = _isSameDay(d, now);
            final hasEvent = calState.hasEventsOnDate(d);

            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _selectDate(d),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                decoration: BoxDecoration(
                  color: isSelected
                      ? RhythmPalette.periwinkle
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  border: isSelected && p.isAnime
                      ? Border.all(color: p.inkOutline, width: 1.5)
                      : (isToday && !isSelected
                          ? Border.all(
                              color: RhythmPalette.periwinkle,
                              width: 1.5,
                            )
                          : null),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${d.day}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected || isToday
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? RhythmPalette.onPeriwinkle
                            : (inMonth
                                ? p.onCanvas
                                : p.textMuted.withValues(alpha: 0.4)),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: hasEvent
                            ? (isSelected
                                ? RhythmPalette.onPeriwinkle
                                : RhythmPalette.sky)
                            : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  List<_TimelineEntry> _buildTimelineEntries({
    required DateTime selectedDate,
    required List<CalendarEventModel> events,
    required List<FocusScheduleModel> schedules,
  }) {
    final result = <_TimelineEntry>[];
    final isoDay = selectedDate.weekday;

    for (final s in schedules) {
      if (!s.enabled || !s.days.contains(isoDay)) continue;
      final label =
          '${s.startHour.toString().padLeft(2, '0')}:${s.startMinute.toString().padLeft(2, '0')}';
      result.add(
        _TimelineEntry(
          sortMinutes: s.startHour * 60 + s.startMinute,
          timeLabel: label,
          schedule: s,
        ),
      );
    }

    for (final e in events) {
      final label = e.allDay
          ? 'All day'
          : '${e.start.hour.toString().padLeft(2, '0')}:${e.start.minute.toString().padLeft(2, '0')}';
      result.add(
        _TimelineEntry(
          sortMinutes: e.allDay ? 0 : (e.start.hour * 60 + e.start.minute),
          timeLabel: label,
          event: e,
        ),
      );
    }

    result.sort((a, b) => a.sortMinutes.compareTo(b.sortMinutes));
    return result;
  }

  Future<void> _showEventDetailSheet(
    BuildContext context,
    RhythmPalette p,
    CalendarEventModel event,
    List<DeviceCalendarModel> calendars,
  ) async {
    DeviceCalendarModel? matchedCal;
    for (final c in calendars) {
      if (c.id == event.calendarId) {
        matchedCal = c;
        break;
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _EventDetailEditSheet(
        palette: p,
        event: event,
        calendar: matchedCal,
        onStartFocus: () async {
          final pomoNotifier = ref.read(pomodoroProvider.notifier);
          pomoNotifier.setSessionLabel(event.title);
          if (!ref.read(pomodoroProvider).isRunning) {
            await pomoNotifier.start();
          }
          ref.read(mainTabProvider.notifier).setTab(1);
          if (context.mounted) {
            Navigator.of(context).pop();
          }
        },
        onSave: ({
          required String title,
          required String description,
          required DateTime start,
          required DateTime end,
          required bool allDay,
        }) async {
          await ref.read(calendarProvider.notifier).updateEvent(
                eventId: event.id,
                title: title,
                description: description,
                start: start,
                end: end,
                allDay: allDay,
              );
        },
        onDelete: () async {
          await ref.read(calendarProvider.notifier).deleteEvent(event.id);
        },
      ),
    );
  }

  Future<void> _showAddEventSheet(
    BuildContext context,
    RhythmPalette p,
    List<DeviceCalendarModel> calendars,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _AddEventSheet(
        palette: p,
        calendars: calendars,
        initialDate: _selectedDate,
        onSave: ({
          required String calendarId,
          required String title,
          required String description,
          required DateTime start,
          required DateTime end,
        }) =>
            ref.read(calendarProvider.notifier).createEvent(
                  calendarId: calendarId,
                  title: title,
                  description: description,
                  start: start,
                  end: end,
                ),
      ),
    );
  }
}

class _AddEventSheet extends StatefulWidget {
  const _AddEventSheet({
    required this.palette,
    required this.calendars,
    required this.initialDate,
    required this.onSave,
  });

  final RhythmPalette palette;
  final List<DeviceCalendarModel> calendars;
  final DateTime initialDate;
  final Future<void> Function({
    required String calendarId,
    required String title,
    required String description,
    required DateTime start,
    required DateTime end,
  }) onSave;

  @override
  State<_AddEventSheet> createState() => _AddEventSheetState();
}

class _AddEventSheetState extends State<_AddEventSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late String _selectedCalendarId;
  late DateTime _eventDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descController = TextEditingController();
    _selectedCalendarId = widget.calendars.first.id;
    _eventDate = widget.initialDate;
    final now = TimeOfDay.now();
    _startTime = now;
    _endTime = TimeOfDay(hour: (now.hour + 1) % 24, minute: now.minute);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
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
            Text(
              'New Calendar Event',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: p.onCanvas,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedCalendarId,
              isExpanded: true,
              items: widget.calendars
                  .map(
                    (cal) => DropdownMenuItem<String>(
                      value: cal.id,
                      child: Text(
                        cal.accountName.isNotEmpty
                            ? '${cal.name} (${cal.accountName})'
                            : cal.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedCalendarId = val);
                }
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Event title (e.g. Design System Review)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descController,
              decoration: const InputDecoration(
                hintText: 'Notes (optional)',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _eventDate,
                        firstDate:
                            DateTime.now().subtract(const Duration(days: 30)),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setState(() => _eventDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceInset,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${_eventDate.day}/${_eventDate.month}/${_eventDate.year}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.onCanvas,
                          fontFeatures: const [
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      final s = await showTimePicker(
                        context: context,
                        initialTime: _startTime,
                      );
                      if (s == null || !context.mounted) return;
                      final e = await showTimePicker(
                        context: context,
                        initialTime: _endTime,
                      );
                      setState(() {
                        _startTime = s;
                        if (e != null) _endTime = e;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceInset,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${_startTime.format(context)} - ${_endTime.format(context)}',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.onCanvas,
                          fontFeatures: const [
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: RhythmPalette.periwinkle,
                  foregroundColor: RhythmPalette.onPeriwinkle,
                ),
                onPressed: _isSaving
                    ? null
                    : () async {
                        final title = _titleController.text.trim();
                        if (title.isEmpty) return;

                        setState(() => _isSaving = true);
                        FocusScope.of(context).unfocus();

                        final start = DateTime(
                          _eventDate.year,
                          _eventDate.month,
                          _eventDate.day,
                          _startTime.hour,
                          _startTime.minute,
                        );
                        var end = DateTime(
                          _eventDate.year,
                          _eventDate.month,
                          _eventDate.day,
                          _endTime.hour,
                          _endTime.minute,
                        );
                        if (!end.isAfter(start)) {
                          end = start.add(const Duration(hours: 1));
                        }

                        await widget.onSave(
                          calendarId: _selectedCalendarId,
                          title: title,
                          description: _descController.text.trim(),
                          start: start,
                          end: end,
                        );
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                child: const Text('Save Event'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusScheduleTimelineBlock extends StatelessWidget {
  const _FocusScheduleTimelineBlock({
    required this.schedule,
    required this.palette,
  });

  final FocusScheduleModel schedule;
  final RhythmPalette palette;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedScheduleBorderPainter(
        color: RhythmPalette.mint,
        radius: 20,
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.mintTint,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    schedule.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.onMintTint,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    schedule.formattedRange,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: palette.onMintTint,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.lock_rounded,
              size: 18,
              color: palette.onMintTint,
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarEventTimelineBlock extends StatelessWidget {
  const _CalendarEventTimelineBlock({
    required this.event,
    required this.palette,
    required this.onTap,
  });

  final CalendarEventModel event;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.skyTint,
          borderRadius: BorderRadius.circular(20),
          border: palette.isAnime
              ? Border.all(color: palette.inkOutline, width: 1.5)
              : null,
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 5,
                decoration: BoxDecoration(
                  color: RhythmPalette.sky,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: palette.onSkyTint,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${event.formattedTimeRange} • Google Calendar',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.onSkyTint,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: palette.onSkyTint.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventDetailEditSheet extends StatefulWidget {
  const _EventDetailEditSheet({
    required this.palette,
    required this.event,
    required this.onStartFocus,
    required this.onSave,
    required this.onDelete,
    this.calendar,
  });

  final RhythmPalette palette;
  final CalendarEventModel event;
  final DeviceCalendarModel? calendar;
  final Future<void> Function() onStartFocus;
  final Future<void> Function({
    required String title,
    required String description,
    required DateTime start,
    required DateTime end,
    required bool allDay,
  }) onSave;
  final Future<void> Function() onDelete;

  @override
  State<_EventDetailEditSheet> createState() => _EventDetailEditSheetState();
}

class _EventDetailEditSheetState extends State<_EventDetailEditSheet> {
  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late DateTime _selectedDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late bool _allDay;
  bool _isEditing = false;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.event.title);
    _descController = TextEditingController(text: widget.event.description);
    _selectedDate = DateTime(
      widget.event.start.year,
      widget.event.start.month,
      widget.event.start.day,
    );
    _startTime = TimeOfDay.fromDateTime(widget.event.start);
    _endTime = TimeOfDay.fromDateTime(widget.event.end);
    _allDay = widget.event.allDay;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  String _durationLabel() {
    if (widget.event.allDay) return 'All day';
    final diffMin =
        widget.event.end.difference(widget.event.start).inMinutes.clamp(0, 14400);
    if (diffMin >= 60) {
      final h = diffMin ~/ 60;
      final m = diffMin % 60;
      return m > 0 ? '${h}h ${m}m' : '${h}h';
    }
    return '${diffMin}m';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final ev = widget.event;
    final dateHeader =
        '${_weekdays[ev.start.weekday - 1]}, ${_months[ev.start.month - 1]} ${ev.start.day}';
    final accountLabel = widget.calendar != null &&
            widget.calendar!.accountName.isNotEmpty
        ? 'Google Calendar • ${widget.calendar!.accountName}'
        : 'Google Calendar';

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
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

            // Header Row
            Row(
              children: [
                Container(
                  width: 5,
                  height: 26,
                  decoration: BoxDecoration(
                    color: RhythmPalette.sky,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit Calendar Event' : ev.title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.onCanvas,
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _isBusy
                      ? null
                      : () => setState(() => _isEditing = !_isEditing),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.periwinkleTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isEditing ? Icons.close_rounded : Icons.edit_rounded,
                      size: 18,
                      color: p.onPeriwinkleTint,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _isBusy ? null : _confirmDelete,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.coralTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: p.onCoralTint,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Account Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: p.skyTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: RhythmPalette.sky,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      accountLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.onSkyTint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (!_isEditing) ...[
              // View Mode Inset Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surfaceInset,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 18,
                          color: RhythmPalette.sky,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$dateHeader • ${ev.formattedTimeRange} (${_durationLabel()})',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.onCanvas,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (ev.description.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.notes_rounded,
                            size: 18,
                            color: p.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ev.description,
                              style: TextStyle(
                                fontSize: 13,
                                color: p.onCanvas,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (ev.location.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: RhythmPalette.peach,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ev.location,
                              style: TextStyle(
                                fontSize: 13,
                                color: p.onCanvas,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Start Focus for This CTA
              SizedBox(
                width: double.infinity,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _isBusy
                      ? null
                      : () async {
                          Navigator.of(context).pop();
                          await widget.onStartFocus();
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: p.mintTint,
                      borderRadius: BorderRadius.circular(999),
                      border: p.isAnime
                          ? Border.all(color: p.inkOutline, width: 1.5)
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          size: 20,
                          color: p.onMintTint,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Start Focus for This',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.onMintTint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ] else ...[
              // Edit Mode
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(hintText: 'Event title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _descController,
                maxLines: 2,
                decoration: const InputDecoration(hintText: 'Notes (optional)'),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _allDay,
                onChanged: (v) => setState(() => _allDay = v),
                title: const Text('All-day event'),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null && mounted) {
                          setState(() => _selectedDate = picked);
                        }
                      },
                      child: Text(
                        '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                      ),
                    ),
                  ),
                  if (!_allDay) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final s = await showTimePicker(
                            context: context,
                            initialTime: _startTime,
                          );
                          if (s == null || !context.mounted) return;
                          final e = await showTimePicker(
                            context: context,
                            initialTime: _endTime,
                          );
                          if (!mounted) return;
                          setState(() {
                            _startTime = s;
                            if (e != null) _endTime = e;
                          });
                        },
                        child: Text(
                          '${_startTime.format(context)} - ${_endTime.format(context)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: RhythmPalette.coral,
                        side: const BorderSide(color: RhythmPalette.coral),
                      ),
                      onPressed: _isBusy ? null : _confirmDelete,
                      child: const Text('Delete Event'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isBusy ? null : _handleSave,
                      child: const Text('Save Changes'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _handleSave() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    setState(() => _isBusy = true);
    FocusScope.of(context).unfocus();

    final startDt = _allDay
        ? DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day)
        : DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
            _startTime.hour,
            _startTime.minute,
          );
    var endDt = _allDay
        ? startDt.add(const Duration(days: 1))
        : DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
            _endTime.hour,
            _endTime.minute,
          );
    if (!endDt.isAfter(startDt)) {
      endDt = startDt.add(const Duration(hours: 1));
    }

    await widget.onSave(
      title: title,
      description: _descController.text.trim(),
      start: startDt,
      end: endDt,
      allDay: _allDay,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Event?'),
        content: Text(
          'Remove "${widget.event.title}" from your Google Calendar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _isBusy = true);
      await widget.onDelete();
      if (mounted) Navigator.of(context).pop();
    }
  }
}

class _DashedScheduleBorderPainter extends CustomPainter {
  _DashedScheduleBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = (dist + 6).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedScheduleBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
