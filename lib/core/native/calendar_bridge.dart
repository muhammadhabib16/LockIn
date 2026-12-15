import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/data/models/calendar_event_model.dart';

class CalendarBridge {
  const CalendarBridge();

  static const MethodChannel _channel =
      MethodChannel('com.bos.productivity/calendar');

  Future<bool> hasCalendarPermission() async {
    final result = await _channel.invokeMethod<bool>('hasCalendarPermission');
    return result ?? false;
  }

  Future<bool> requestCalendarPermission() async {
    final result =
        await _channel.invokeMethod<bool>('requestCalendarPermission');
    return result ?? false;
  }

  Future<List<DeviceCalendarModel>> getCalendars() async {
    final raw = await _channel.invokeMethod<List<Object?>>('getCalendars');
    if (raw == null) return const [];
    return raw
        .whereType<Map<Object?, Object?>>()
        .map(DeviceCalendarModel.fromMap)
        .toList(growable: false);
  }

  Future<List<CalendarEventModel>> getEvents({
    required DateTime start,
    required DateTime end,
  }) async {
    final raw = await _channel.invokeMethod<List<Object?>>(
      'getEvents',
      {
        'startMs': start.millisecondsSinceEpoch,
        'endMs': end.millisecondsSinceEpoch,
      },
    );
    if (raw == null) return const [];
    return raw
        .whereType<Map<Object?, Object?>>()
        .map(CalendarEventModel.fromMap)
        .toList(growable: false);
  }

  Future<String?> createEvent({
    required String calendarId,
    required String title,
    String description = '',
    required DateTime start,
    required DateTime end,
    bool allDay = false,
  }) async {
    return _channel.invokeMethod<String>(
      'createEvent',
      {
        'calendarId': calendarId,
        'title': title,
        'description': description,
        'startMs': start.millisecondsSinceEpoch,
        'endMs': end.millisecondsSinceEpoch,
        'allDay': allDay,
      },
    );
  }

  Future<bool> updateEvent({
    required String eventId,
    required String title,
    String description = '',
    required DateTime start,
    required DateTime end,
    bool allDay = false,
  }) async {
    final result = await _channel.invokeMethod<bool>(
      'updateEvent',
      {
        'eventId': eventId,
        'title': title,
        'description': description,
        'startMs': start.millisecondsSinceEpoch,
        'endMs': end.millisecondsSinceEpoch,
        'allDay': allDay,
      },
    );
    return result ?? false;
  }

  Future<bool> deleteEvent(String eventId) async {
    final result = await _channel.invokeMethod<bool>(
      'deleteEvent',
      {'eventId': eventId},
    );
    return result ?? false;
  }
}

final calendarBridgeProvider = Provider<CalendarBridge>((ref) {
  return const CalendarBridge();
});
