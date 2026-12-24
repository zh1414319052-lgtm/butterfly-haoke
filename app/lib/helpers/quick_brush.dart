import 'dart:convert';

import 'package:dart_leap/dart_leap.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuickBrushSlot {
  final SRGBColor color;
  final double width;

  const QuickBrushSlot({required this.color, required this.width});

  Map<String, dynamic> toJson() => {'c': color.value, 'w': width};

  factory QuickBrushSlot.fromJson(Map<String, dynamic> json) {
    final c = json['c'];
    final w = json['w'];
    final colorValue = c is int ? c : 0xFF1E1E1E;
    final widthValue = w is num ? w.toDouble().clamp(0.5, 100.0) : 3.0;
    return QuickBrushSlot(color: SRGBColor(colorValue), width: widthValue);
  }
}

class QuickBrushStore {
  static const _prefsKey = 'haoke_quick_brush_slots';

  static const List<QuickBrushSlot> defaultSlots = [
    QuickBrushSlot(color: SRGBColor(0xFF1E1E1E), width: 3.0),
    QuickBrushSlot(color: SRGBColor(0xFFE53935), width: 3.0),
    QuickBrushSlot(color: SRGBColor(0xFF1E88E5), width: 3.0),
    QuickBrushSlot(color: SRGBColor(0x77FFD600), width: 16.0),
  ];

  static final ValueNotifier<List<QuickBrushSlot>> slots = ValueNotifier(
    List<QuickBrushSlot>.unmodifiable(defaultSlots),
  );

  static bool _loaded = false;
  static Future<void>? _loading;

  static Future<void> ensureLoaded() {
    if (_loaded) return Future.value();
    return _loading ??= _loadInternal();
  }

  static Future<void> _loadInternal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List && decoded.length == defaultSlots.length) {
          final parsed = <QuickBrushSlot>[];
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              parsed.add(QuickBrushSlot.fromJson(item));
            } else if (item is Map) {
              parsed.add(
                QuickBrushSlot.fromJson(item.cast<String, dynamic>()),
              );
            }
          }
          if (parsed.length == defaultSlots.length) {
            slots.value = List<QuickBrushSlot>.unmodifiable(parsed);
          }
        }
      }
    } catch (_) {
      // Keep default slots on malformed preferences.
    } finally {
      _loaded = true;
      _loading = null;
    }
  }

  static Future<void> saveSlot(
    int index,
    SRGBColor color,
    double width,
  ) async {
    if (index < 0 || index >= defaultSlots.length) return;
    await ensureLoaded();
    final updated = List<QuickBrushSlot>.from(slots.value);
    updated[index] = QuickBrushSlot(
      color: color,
      width: width.clamp(0.5, 100.0),
    );
    slots.value = List<QuickBrushSlot>.unmodifiable(updated);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  static Future<void> reset() async {
    slots.value = List<QuickBrushSlot>.unmodifiable(defaultSlots);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {}
  }
}
