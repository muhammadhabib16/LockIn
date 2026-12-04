import 'package:flutter/material.dart';

class DeviceCalendarModel {
  const DeviceCalendarModel({
    required this.id,
    required this.name,
    required this.accountName,
    required this.colorValue,
    required this.isPrimary,
    required this.isWritable,
  });

  final String id;
  final String name;
  final String accountName;
  final int colorValue;
  final bool isPrimary;
  final bool isWritable;

  Color get color => Color(colorValue);

  factory DeviceCalendarModel.fromMap(Map<Object?, Object?> map) {
    return DeviceCalendarModel(
      id: (map['id'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Kalender',
      accountName: (map['accountName'] as String?) ?? '',
      colorValue: (map['color'] as int?) ?? 0xFF5B7CFA,
      isPrimary: (map['isPrimary'] as bool?) ?? false,
      isWritable: (map['isWritable'] as bool?) ?? false,
    );
  }
}

class CalendarEventModel {
  const CalendarEventModel({
    required this.id,
    required this.calendarId,
    required this.title,
    required this.description,
    required this.start,
    required this.end,
    required this.allDay,
    required this.location,
  });

  final String id;
  final String calendarId;
  final String title;
  final String description;
  final DateTime start;
  final DateTime end;
  final bool allDay;
  final String location;

  bool get isToday {
    final now = DateTime.now();
    return start.year == now.year &&
        start.month == now.month &&
        start.day == now.day;
  }

  String get formattedTimeRange {
    if (allDay) return 'Sepanjang hari';
    String hhmm(DateTime dt) =>
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return '${hhmm(start)} – ${hhmm(end)}';
  }

  String get formattedDate {
    return '${start.day.toString().padLeft(2, '0')}/${start.month.toString().padLeft(2, '0')}/${start.year}';
  }

  factory CalendarEventModel.fromMap(Map<Object?, Object?> map) {
    final startMs = (map['startMs'] as num?)?.toInt() ?? 0;
    final endMs = (map['endMs'] as num?)?.toInt() ?? startMs;
    return CalendarEventModel(
      id: (map['id'] as String?) ?? '',
      calendarId: (map['calendarId'] as String?) ?? '',
      title: (map['title'] as String?) ?? '(Tanpa Judul)',
      description: (map['description'] as String?) ?? '',
      start: DateTime.fromMillisecondsSinceEpoch(startMs),
      end: DateTime.fromMillisecondsSinceEpoch(endMs),
      allDay: (map['allDay'] as bool?) ?? false,
      location: (map['location'] as String?) ?? '',
    );
  }
}
