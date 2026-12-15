import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/calendar_bridge.dart';
import 'package:lockinapp/data/models/calendar_event_model.dart';

class CalendarState {
  const CalendarState({
    required this.hasPermission,
    required this.calendars,
    required this.events,
    required this.loadedMonth,
  });

  final bool hasPermission;
  final List<DeviceCalendarModel> calendars;
  final List<CalendarEventModel> events;
  final DateTime loadedMonth;

  List<DeviceCalendarModel> get writableCalendars =>
      calendars.where((c) => c.isWritable).toList(growable: false);

  List<CalendarEventModel> get todayEvents =>
      events.where((e) => e.isToday).toList(growable: false);

  List<CalendarEventModel> eventsForDate(DateTime date) {
    return events.where((e) {
      return e.start.year == date.year &&
          e.start.month == date.month &&
          e.start.day == date.day;
    }).toList(growable: false);
  }

  bool hasEventsOnDate(DateTime date) {
    return events.any((e) {
      return e.start.year == date.year &&
          e.start.month == date.month &&
          e.start.day == date.day;
    });
  }
}

class CalendarNotifier extends AsyncNotifier<CalendarState> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Future<CalendarState> build() async {
    return _loadCalendarData(_focusedMonth);
  }

  Future<CalendarState> _loadCalendarData(DateTime month) async {
    final bridge = ref.read(calendarBridgeProvider);
    final hasPerm = await bridge.hasCalendarPermission();
    if (!hasPerm) {
      return CalendarState(
        hasPermission: false,
        calendars: const [],
        events: const [],
        loadedMonth: month,
      );
    }

    final firstOfMonth = DateTime(month.year, month.month, 1);
    final nextMonth = DateTime(month.year, month.month + 1, 1);
    final startRange = firstOfMonth.subtract(const Duration(days: 7));
    final endRange = nextMonth.add(const Duration(days: 7));

    final calendars = await bridge.getCalendars();
    final events = await bridge.getEvents(start: startRange, end: endRange);

    return CalendarState(
      hasPermission: true,
      calendars: calendars,
      events: events,
      loadedMonth: firstOfMonth,
    );
  }

  Future<void> ensureMonthLoaded(DateTime date) async {
    final targetMonth = DateTime(date.year, date.month);
    if (_focusedMonth.year == targetMonth.year &&
        _focusedMonth.month == targetMonth.month) {
      return;
    }
    _focusedMonth = targetMonth;
    state = await AsyncValue.guard(() => _loadCalendarData(_focusedMonth));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _loadCalendarData(_focusedMonth));
  }

  Future<void> requestPermission() async {
    final granted =
        await ref.read(calendarBridgeProvider).requestCalendarPermission();
    if (granted) {
      await refresh();
    }
  }

  Future<void> createEvent({
    required String calendarId,
    required String title,
    String description = '',
    required DateTime start,
    required DateTime end,
    bool allDay = false,
  }) async {
    await ref.read(calendarBridgeProvider).createEvent(
          calendarId: calendarId,
          title: title,
          description: description,
          start: start,
          end: end,
          allDay: allDay,
        );
    await refresh();
  }

  Future<bool> updateEvent({
    required String eventId,
    required String title,
    String description = '',
    required DateTime start,
    required DateTime end,
    bool allDay = false,
  }) async {
    final ok = await ref.read(calendarBridgeProvider).updateEvent(
          eventId: eventId,
          title: title,
          description: description,
          start: start,
          end: end,
          allDay: allDay,
        );
    await refresh();
    return ok;
  }

  Future<bool> deleteEvent(String eventId) async {
    final ok = await ref.read(calendarBridgeProvider).deleteEvent(eventId);
    await refresh();
    return ok;
  }
}

final calendarProvider = AsyncNotifierProvider<CalendarNotifier, CalendarState>(
  CalendarNotifier.new,
);
