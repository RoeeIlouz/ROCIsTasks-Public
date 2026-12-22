/// Times given to a due date chosen without one: the add screen's quick-date
/// chips, the quick-add sheet and natural-language dates ("today",
/// "friday") all use these, so a day means the same time everywhere.
class DueDateDefaults {
  DueDateDefaults._();

  /// "Today" ends the working day at 18:00; after that, the day's last minute.
  static const int todayHour = 18;

  /// Any later day starts the morning (Tomorrow, Next week, a picked date).
  static const int dayHour = 9;

  /// "This weekend": Saturday morning.
  static const int weekendHour = 10;

  /// [day] at its default time, as seen at [now].
  static DateTime forDay(DateTime day, DateTime now) {
    if (day.year == now.year && day.month == now.month && day.day == now.day) {
      return today(now);
    }
    return DateTime(day.year, day.month, day.day, dayHour);
  }

  static DateTime today(DateTime now) => now.hour >= todayHour
      ? DateTime(now.year, now.month, now.day, 23, 59)
      : DateTime(now.year, now.month, now.day, todayHour);

  static DateTime tomorrow(DateTime now) =>
      DateTime(now.year, now.month, now.day + 1, dayHour);

  static DateTime thisWeekend(DateTime now) {
    var daysUntilSaturday = (DateTime.saturday - now.weekday) % 7;
    if (daysUntilSaturday == 0 && now.hour >= 12) daysUntilSaturday = 1;
    return DateTime(
      now.year,
      now.month,
      now.day + daysUntilSaturday,
      weekendHour,
    );
  }

  /// Next Monday morning (a week from today on a Monday).
  static DateTime nextWeek(DateTime now) {
    var daysUntilNextMonday = (DateTime.monday - now.weekday + 7) % 7;
    if (daysUntilNextMonday == 0) daysUntilNextMonday = 7;
    return DateTime(
      now.year,
      now.month,
      now.day + daysUntilNextMonday,
      dayHour,
    );
  }
}
