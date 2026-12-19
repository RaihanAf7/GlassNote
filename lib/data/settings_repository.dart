import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

enum SortMode { standar, warna }

const settingsBoxName = 'settings';

/// Disimpan permanen di Hive (box `settings`).
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.accent = const Color(0xFF4F6BED),
    this.glassOpacity = 0.30,
    this.sortMode = SortMode.standar,
    this.autoSync = true,
    this.syncUid,
    this.lastSync,
  });

  final ThemeMode themeMode;
  final Color accent;
  final double glassOpacity;
  final SortMode sortMode;

  /// Sinkron otomatis setelah catatan berubah (hanya jika sudah masuk).
  final bool autoSync;

  /// UID akun yang kuncinya sudah tertaut di perangkat ini.
  final String? syncUid;
  final DateTime? lastSync;

  AppSettings copyWith({
    ThemeMode? themeMode,
    Color? accent,
    double? glassOpacity,
    SortMode? sortMode,
    bool? autoSync,
    String? syncUid,
    bool clearSyncUid = false,
    DateTime? lastSync,
    bool clearLastSync = false,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        accent: accent ?? this.accent,
        glassOpacity: glassOpacity ?? this.glassOpacity,
        sortMode: sortMode ?? this.sortMode,
        autoSync: autoSync ?? this.autoSync,
        syncUid: clearSyncUid ? null : (syncUid ?? this.syncUid),
        lastSync: clearLastSync ? null : (lastSync ?? this.lastSync),
      );
}

class SettingsNotifier extends Notifier<AppSettings> {
  Box get _box => Hive.box(settingsBoxName);

  T _get<T>(String key, T fallback) {
    final v = _box.get(key);
    return v is T ? v : fallback;
  }

  @override
  AppSettings build() {
    const d = AppSettings();
    final themeIdx = _get<int>('themeMode', d.themeMode.index);
    final sortIdx = _get<int>('sortMode', d.sortMode.index);
    final last = _get<String?>('lastSync', null);
    return AppSettings(
      themeMode: ThemeMode.values[themeIdx.clamp(0, ThemeMode.values.length - 1)],
      accent: Color(_get<int>('accent', d.accent.toARGB32())),
      glassOpacity: _get<double>('glassOpacity', d.glassOpacity).clamp(0.12, 0.8),
      sortMode: SortMode.values[sortIdx.clamp(0, SortMode.values.length - 1)],
      autoSync: _get<bool>('autoSync', d.autoSync),
      syncUid: _get<String?>('syncUid', null),
      lastSync: last == null ? null : DateTime.tryParse(last),
    );
  }

  void setThemeMode(ThemeMode m) {
    _box.put('themeMode', m.index);
    state = state.copyWith(themeMode: m);
  }

  void setAccent(Color c) {
    _box.put('accent', c.toARGB32());
    state = state.copyWith(accent: c);
  }

  void setGlassOpacity(double v) {
    final x = v.clamp(0.12, 0.8);
    _box.put('glassOpacity', x);
    state = state.copyWith(glassOpacity: x);
  }

  void setSortMode(SortMode m) {
    _box.put('sortMode', m.index);
    state = state.copyWith(sortMode: m);
  }

  void setAutoSync(bool v) {
    _box.put('autoSync', v);
    state = state.copyWith(autoSync: v);
  }

  void setSyncUid(String? uid) {
    if (uid == null) {
      _box.delete('syncUid');
    } else {
      _box.put('syncUid', uid);
    }
    state = state.copyWith(syncUid: uid, clearSyncUid: uid == null);
  }

  void setLastSync(DateTime? t) {
    if (t == null) {
      _box.delete('lastSync');
    } else {
      _box.put('lastSync', t.toIso8601String());
    }
    state = state.copyWith(lastSync: t, clearLastSync: t == null);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
