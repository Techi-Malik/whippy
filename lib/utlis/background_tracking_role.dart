import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

class BackgroundTrackingRole {
  static const String customer = 'customer';
  static const String driver = 'driver';
  static const String _prefKey = 'background_tracking_role';
  static Future<void> _queue = Future<void>.value();

  static Future<T> runExclusive<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _queue = _queue
        .then((_) async {
          try {
            completer.complete(await action());
          } catch (e, st) {
            completer.completeError(e, st);
          }
        })
        .catchError((_) {});
    return completer.future;
  }

  static Future<String> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      return (prefs.getString(_prefKey) ?? '').trim();
    } catch (_) {
      return '';
    }
  }

  static Future<void> set(String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, role);
  }

  static Future<void> clearIf(String role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      if ((prefs.getString(_prefKey) ?? '').trim() == role) {
        await prefs.remove(_prefKey);
      }
    } catch (_) {}
  }

  static Future<bool> waitUntilStopped(
    Future<bool> Function() isRunning, {
    int attempts = 15,
    Duration interval = const Duration(milliseconds: 200),
  }) async {
    for (var i = 0; i < attempts; i++) {
      try {
        if (!await isRunning()) return true;
      } catch (_) {
        return true;
      }
      await Future<void>.delayed(interval);
    }
    try {
      return !await isRunning();
    } catch (_) {
      return true;
    }
  }
}
