import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/calendar_bridge.dart';
import 'package:lockinapp/data/models/calendar_event_model.dart';

class CalendarState {
  const CalendarState({
    required this.hasPermission,
    required this.calendars,
    required this.events,
  });

  final bool hasPermission;
  final List<DeviceCalendarModel> calendars;
  final List<CalendarEventModel> events;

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
}

class CalendarNotifier extends AsyncNotifier<CalendarState> {
  @override
  Future<CalendarState> build() async {
    return _loadCalendarData();
  }

  Future<CalendarState> _loadCalendarData() async {
    final bridge = ref.read(calendarBridgeProvider);
    final hasPerm = await bridge.hasCalendarPermission();
    if (!hasPerm) {
      return const CalendarState(
        hasPermission: false,
        calendars: [],
        events: [],
      );
    }

    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final monday =
        startOfToday.subtract(Duration(days: startOfToday.weekday - 1));
    final endRange = monday.add(const Duration(days: 14));

    final calendars = await bridge.getCalendars();
    final events = await bridge.getEvents(start: monday, end: endRange);

    return CalendarState(
      hasPermission: true,
      calendars: calendars,
      events: events,
    );
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_loadCalendarData);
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
}

final calendarProvider = AsyncNotifierProvider<CalendarNotifier, CalendarState>(
  CalendarNotifier.new,
);
