/// DST-safe local calendar-day arithmetic utilities.
///
/// In Dart, subtracting `Duration(days: 1)` from a local `DateTime(y, m, d)`
/// subtracts exactly 24 real hours. On the morning after a DST Spring-Forward
/// transition (a 23-hour local day), `DateTime(y, m, d).subtract(Duration(days: 1))`
/// lands on **two calendar days earlier at 23:00**, silently shifting clinical
/// Last Known Well (LKW) timestamps by 24 hours.
///
/// Similarly, `DateTime(y, m, d).difference(other).inDays` divides elapsed
/// real hours by 24, causing a 23-hour Spring-Forward day to return `0`
/// ("Today") instead of `1` ("Yesterday").
///
/// Always use these pure calendar-day helpers for day selection, clamping,
/// and "Today" / "Yesterday" labeling.
class CalendarDateUtils {
  const CalendarDateUtils._();

  /// Returns local midnight (`00:00:00`) for the calendar date of [value].
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Adds [days] calendar days (may be negative) without DST 23h/25h drift.
  ///
  /// Dart's `DateTime(year, month, day + delta)` normalizes underflow/overflow
  /// across month, year, and leap-year boundaries automatically.
  static DateTime addCalendarDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  /// Subtracts [days] calendar days without DST 23h/25h drift.
  static DateTime subtractCalendarDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day - days);

  /// Returns local midnight for the calendar day immediately preceding [reference].
  static DateTime yesterdayOf(DateTime reference) =>
      subtractCalendarDays(reference, 1);

  /// Exact whole-calendar-day difference (`newer - older`) immune to DST
  /// Spring-Forward (23h) and Fall-Back (25h) transitions.
  ///
  /// Returns `0` for the same calendar date, `1` when [older] is yesterday
  /// relative to [newer], `-1` when [older] is tomorrow, etc.
  static int calendarDayDifference(DateTime newer, DateTime older) =>
      DateTime.utc(newer.year, newer.month, newer.day)
          .difference(DateTime.utc(older.year, older.month, older.day))
          .inDays;

  /// True when [a] and [b] fall on the same local calendar year/month/day.
  static bool isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Combines a calendar date [date] with wall-clock [hour]:[minute] cleanly.
  static DateTime combineDateAndTime(DateTime date, int hour, int minute) =>
      DateTime(date.year, date.month, date.day, hour, minute);

  /// Returns `'Today'`, `'Yesterday'`, or `null` for other dates relative to [reference].
  static String? relativeDayLabel(DateTime target, DateTime reference) {
    final diff = calendarDayDifference(reference, target);
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return null;
  }
}

/// Top-level convenience alias for [CalendarDateUtils.calendarDayDifference].
int calendarDayDifference(DateTime newer, DateTime older) =>
    CalendarDateUtils.calendarDayDifference(newer, older);

/// Top-level convenience alias for [CalendarDateUtils.subtractCalendarDays].
DateTime subtractCalendarDays(DateTime date, int days) =>
    CalendarDateUtils.subtractCalendarDays(date, days);
