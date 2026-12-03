class WeeklyUsage {
  const WeeklyUsage({required this.weekStartedOn, required this.used});

  final DateTime weekStartedOn;
  final int used;

  static DateTime weekStart(DateTime value) {
    final date = DateTime(value.year, value.month, value.day);
    return date.subtract(Duration(days: date.weekday - DateTime.monday));
  }

  WeeklyUsage rolledOver(DateTime now) {
    final currentWeek = weekStart(now);
    return currentWeek == weekStartedOn ? this : WeeklyUsage(weekStartedOn: currentWeek, used: 0);
  }

  WeeklyUsage recordUse(DateTime now) {
    final current = rolledOver(now);
    return WeeklyUsage(weekStartedOn: current.weekStartedOn, used: current.used + 1);
  }
}
