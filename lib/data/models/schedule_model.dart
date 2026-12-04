class FocusScheduleModel {
  const FocusScheduleModel({
    required this.id,
    required this.name,
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    required this.days,
    this.enabled = true,
  });

  final String id;
  final String name;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
  final List<int> days; // ISO 1=Sen .. 7=Min
  final bool enabled;

  static const Map<int, String> dayLabels = {
    1: 'Sen',
    2: 'Sel',
    3: 'Rab',
    4: 'Kam',
    5: 'Jum',
    6: 'Sab',
    7: 'Min',
  };

  String get formattedRange {
    String fmt(int h, int m) =>
        '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    return '${fmt(startHour, startMinute)} – ${fmt(endHour, endMinute)}';
  }

  String get formattedDays {
    if (days.length == 7) return 'Setiap hari';
    final sorted = List<int>.from(days)..sort();
    if (sorted.length == 5 && sorted.first == 1 && sorted.last == 5) {
      return 'Sen – Jum';
    }
    return sorted.map((d) => dayLabels[d] ?? '').join(', ');
  }

  FocusScheduleModel copyWith({
    String? id,
    String? name,
    int? startHour,
    int? startMinute,
    int? endHour,
    int? endMinute,
    List<int>? days,
    bool? enabled,
  }) {
    return FocusScheduleModel(
      id: id ?? this.id,
      name: name ?? this.name,
      startHour: startHour ?? this.startHour,
      startMinute: startMinute ?? this.startMinute,
      endHour: endHour ?? this.endHour,
      endMinute: endMinute ?? this.endMinute,
      days: days ?? this.days,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'name': name,
      'startHour': startHour,
      'startMinute': startMinute,
      'endHour': endHour,
      'endMinute': endMinute,
      'days': days,
      'enabled': enabled,
    };
  }

  factory FocusScheduleModel.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'];
    final parsedDays = <int>[];
    if (rawDays is List) {
      for (final d in rawDays) {
        if (d is num) parsedDays.add(d.toInt());
      }
    }
    return FocusScheduleModel(
      id: (json['id'] as String?) ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: (json['name'] as String?) ?? 'Fokus',
      startHour: (json['startHour'] as num?)?.toInt() ?? 8,
      startMinute: (json['startMinute'] as num?)?.toInt() ?? 0,
      endHour: (json['endHour'] as num?)?.toInt() ?? 12,
      endMinute: (json['endMinute'] as num?)?.toInt() ?? 0,
      days: parsedDays.isEmpty ? const [1, 2, 3, 4, 5] : parsedDays,
      enabled: (json['enabled'] as bool?) ?? true,
    );
  }
}
