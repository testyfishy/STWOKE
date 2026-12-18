import 'package:flutter_test/flutter_test.dart';
import 'package:stwoke/core/utils/calendar_date_utils.dart';

void main() {
  group('CalendarDateUtils — DST-safe calendar arithmetic (P0-2)', () {
    test('subtractCalendarDays & yesterdayOf never shift by 2 days on Spring-Forward or Fall-Back', () {
      // US Spring-Forward 2026: Sunday March 8 (23-hour day) -> Monday March 9
      final dayAfterSpringForward = DateTime(2026, 3, 9, 0, 15);
      final yesterday = CalendarDateUtils.yesterdayOf(dayAfterSpringForward);
      expect(yesterday.year, 2026);
      expect(yesterday.month, 3);
      expect(yesterday.day, 8);
      expect(yesterday.hour, 0);
      expect(yesterday.minute, 0);

      // Spring-Forward morning itself -> yesterday is March 7
      final springForwardMorning = DateTime(2026, 3, 8, 8, 30);
      final beforeSpringForward =
          CalendarDateUtils.yesterdayOf(springForwardMorning);
      expect(beforeSpringForward, DateTime(2026, 3, 7));

      // US Fall-Back 2026: Sunday Nov 1 (25-hour day) -> Monday Nov 2
      final dayAfterFallBack = DateTime(2026, 11, 2, 1, 0);
      final fallBackYesterday = CalendarDateUtils.yesterdayOf(dayAfterFallBack);
      expect(fallBackYesterday, DateTime(2026, 11, 1));

      // 30-day lookback across Spring-Forward and leap/month boundaries
      final thirtyDaysBefore = subtractCalendarDays(DateTime(2026, 3, 9), 30);
      expect(thirtyDaysBefore, DateTime(2026, 2, 7));
      expect(
        calendarDayDifference(DateTime(2026, 3, 9), thirtyDaysBefore),
        30,
      );

      // Year & leap-year boundaries
      expect(
        CalendarDateUtils.yesterdayOf(DateTime(2026, 1, 1, 0, 5)),
        DateTime(2025, 12, 31),
      );
      expect(
        CalendarDateUtils.yesterdayOf(DateTime(2028, 3, 1, 9, 0)),
        DateTime(2028, 2, 29),
      );
    });

    test('calendarDayDifference & relativeDayLabel return exact calendar day deltas across DST transitions', () {
      // Even when wall-clock hours between March 8 00:00 and March 9 00:00 are 23h
      // in DST time zones, calendarDayDifference MUST be 1 ("Yesterday"), never 0 ("Today").
      final march9 = DateTime(2026, 3, 9, 0, 5);
      final march8Late = DateTime(2026, 3, 8, 23, 55);
      final march8Early = DateTime(2026, 3, 8, 0, 5);
      final march7 = DateTime(2026, 3, 7, 22, 0);

      expect(calendarDayDifference(march9, march9), 0);
      expect(calendarDayDifference(march9, march8Late), 1);
      expect(calendarDayDifference(march9, march8Early), 1);
      expect(calendarDayDifference(march9, march7), 2);

      expect(CalendarDateUtils.relativeDayLabel(march9, march9), 'Today');
      expect(
        CalendarDateUtils.relativeDayLabel(march8Late, march9),
        'Yesterday',
      );
      expect(CalendarDateUtils.relativeDayLabel(march7, march9), isNull);

      // Fall-Back 25h day (Nov 1 -> Nov 2) MUST also be 1 ("Yesterday")
      final nov2 = DateTime(2026, 11, 2, 0, 10);
      final nov1 = DateTime(2026, 11, 1, 0, 10);
      expect(calendarDayDifference(nov2, nov1), 1);
      expect(CalendarDateUtils.relativeDayLabel(nov1, nov2), 'Yesterday');

      // Same-day and combineDateAndTime helpers
      expect(
        CalendarDateUtils.isSameCalendarDay(
          DateTime(2026, 3, 8, 0, 1),
          DateTime(2026, 3, 8, 23, 59),
        ),
        isTrue,
      );
      expect(
        CalendarDateUtils.combineDateAndTime(DateTime(2026, 3, 8), 14, 35),
        DateTime(2026, 3, 8, 14, 35),
      );
    });
  });
}
