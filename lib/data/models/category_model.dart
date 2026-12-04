import 'package:flutter/material.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.colorHex,
  });

  final int id;
  final String name;
  final String colorHex;

  Color get color {
    final cleaned = colorHex.replaceFirst('#', '').trim();
    if (cleaned.length == 6) {
      final parsed = int.tryParse('FF$cleaned', radix: 16);
      if (parsed != null) return Color(parsed);
    } else if (cleaned.length == 8) {
      final parsed = int.tryParse(cleaned, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return const Color(0xFF6C8CFF);
  }

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: map['id'] as int,
      name: (map['name'] as String?) ?? '',
      colorHex: (map['color_hex'] as String?) ?? '#6C8CFF',
    );
  }

  Map<String, Object?> toInsertMap() {
    return {
      'name': name,
      'color_hex': colorHex,
    };
  }
}
