import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/domain/models/weekly_usage.dart';

void main() {
  group('WeeklyUsage', () {
    test('uses Monday as the beginning of a week', () {
      final start = WeeklyUsage.weekStart(DateTime(2026, 9, 13, 23, 59));

      expect(start, DateTime(2026, 9, 7));
    });

    test('keeps usage during the same week', () {
      final usage = WeeklyUsage(weekStartedOn: DateTime(2026, 9, 7), used: 4);

      expect(usage.rolledOver(DateTime(2026, 9, 13)).used, 4);
    });

    test('resets usage when a new week starts', () {
      final usage = WeeklyUsage(weekStartedOn: DateTime(2026, 9, 7), used: 5);
      final nextWeek = usage.rolledOver(DateTime(2026, 9, 14));

      expect(nextWeek.used, 0);
      expect(nextWeek.weekStartedOn, DateTime(2026, 9, 14));
    });
  });
}
