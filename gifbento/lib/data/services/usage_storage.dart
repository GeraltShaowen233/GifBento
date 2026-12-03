import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/weekly_usage.dart';

abstract interface class UsageStorage {
  Future<WeeklyUsage> load(DateTime now);
  Future<void> save(WeeklyUsage usage);
  Future<bool> loadProCache();
  Future<void> saveProCache(bool value);
}

class SharedPreferencesUsageStorage implements UsageStorage {
  SharedPreferencesUsageStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _weekStartKey = 'access.weekStart';
  static const _usedKey = 'access.used';
  static const _proKey = 'access.proVerified';
  final SharedPreferencesAsync _preferences;

  @override
  Future<WeeklyUsage> load(DateTime now) async {
    final currentWeek = WeeklyUsage.weekStart(now);
    final savedDate = DateTime.tryParse(
      await _preferences.getString(_weekStartKey) ?? '',
    );
    final usage = WeeklyUsage(
      weekStartedOn: savedDate ?? currentWeek,
      used: await _preferences.getInt(_usedKey) ?? 0,
    ).rolledOver(now);
    await save(usage);
    return usage;
  }

  @override
  Future<void> save(WeeklyUsage usage) async {
    await _preferences.setString(
      _weekStartKey,
      usage.weekStartedOn.toIso8601String(),
    );
    await _preferences.setInt(_usedKey, usage.used);
  }

  @override
  Future<bool> loadProCache() async {
    return await _preferences.getBool(_proKey) ?? false;
  }

  @override
  Future<void> saveProCache(bool value) async {
    await _preferences.setBool(_proKey, value);
  }
}
