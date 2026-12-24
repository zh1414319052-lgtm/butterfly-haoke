import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted preferences for Android immersive full-screen writing and edge palm guard.
class ImmersiveModeSettings {
  static const _hideStatusBarKey = 'haoke_hide_status_bar_on_hide_ui';
  static const _edgePalmGuardKey = 'haoke_edge_palm_guard';

  static final ValueNotifier<bool> hideStatusBarOnHideUi = ValueNotifier(true);
  static final ValueNotifier<bool> edgePalmGuard = ValueNotifier(true);

  static bool _loaded = false;
  static Future<void>? _loading;
  static bool _isImmersiveApplied = false;

  static Future<void> ensureLoaded() {
    if (_loaded) return Future.value();
    return _loading ??= _loadInternal();
  }

  static Future<void> _loadInternal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      hideStatusBarOnHideUi.value = prefs.getBool(_hideStatusBarKey) ?? true;
      edgePalmGuard.value = prefs.getBool(_edgePalmGuardKey) ?? true;
    } catch (_) {
      // Fall back to defaults.
    } finally {
      _loaded = true;
      _loading = null;
    }
  }

  static Future<void> setHideStatusBarOnHideUi(bool value) async {
    hideStatusBarOnHideUi.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_hideStatusBarKey, value);
    } catch (_) {}
  }

  static Future<void> setEdgePalmGuard(bool value) async {
    edgePalmGuard.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_edgePalmGuardKey, value);
    } catch (_) {}
  }

  static void applyAndroidImmersive(bool immersive) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (_isImmersiveApplied == immersive) return;
    _isImmersiveApplied = immersive;
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        immersive ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      ),
    );
  }

  static void restoreAndroidSystemUi() {
    if (!_isImmersiveApplied) return;
    applyAndroidImmersive(false);
  }
}
