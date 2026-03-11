/// PST timezone utilities.
/// PST is UTC-8. This is used as the app's reference timezone.
class PstTime {
  /// Returns the current time in PST as year/month/day/hour/min/sec components.
  /// Uses a local DateTime with PST-shifted values.
  static DateTime now() {
    final utc = DateTime.now().toUtc();
    final pst = utc.subtract(const Duration(hours: 8));
    // Re-create as local DateTime to avoid isUtc flag issues
    return DateTime(
      pst.year, pst.month, pst.day,
      pst.hour, pst.minute, pst.second, pst.millisecond,
    );
  }

  /// Returns the start of the current week (Sunday 00:00) in PST.
  static DateTime startOfWeek() {
    final pstNow = now();
    final todayIndex = pstNow.weekday % 7; // 0=Sun..6=Sat
    return DateTime(pstNow.year, pstNow.month, pstNow.day)
        .subtract(Duration(days: todayIndex));
  }

  /// Returns the start of today in PST (midnight).
  static DateTime startOfDay() {
    final pstNow = now();
    return DateTime(pstNow.year, pstNow.month, pstNow.day);
  }

  /// Day name for today in PST.
  static String todayName() {
    const days = [
      'Sunday', 'Monday', 'Tuesday', 'Wednesday',
      'Thursday', 'Friday', 'Saturday',
    ];
    final pstNow = now();
    return days[pstNow.weekday % 7];
  }

  /// Day index (0=Sun..6=Sat) for today in PST.
  static int todayIndex() {
    return now().weekday % 7;
  }

  /// Converts any DateTime to a PST date-only DateTime (midnight, local flag).
  static DateTime toPstDate(DateTime dt) {
    final utc = dt.toUtc();
    final pst = utc.subtract(const Duration(hours: 8));
    return DateTime(pst.year, pst.month, pst.day);
  }

  /// Checks if two DateTimes fall on the same PST date.
  static bool isSamePstDay(DateTime a, DateTime b) {
    final aPst = toPstDate(a);
    final bPst = toPstDate(b);
    return aPst.year == bPst.year &&
        aPst.month == bPst.month &&
        aPst.day == bPst.day;
  }
}
