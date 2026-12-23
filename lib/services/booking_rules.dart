/// Pure time rules for check-in and auto-release (easy to unit test).
class BookingRules {
  BookingRules._();

  /// A booking not checked in this long after its start time is released.
  static const int graceMinutes = 15;

  /// Check-in opens this long before the start time.
  static const int earlyCheckInMinutes = 15;

  static bool canCheckIn(DateTime start, DateTime now) {
    final opens = start.subtract(const Duration(minutes: earlyCheckInMinutes));
    final closes = start.add(const Duration(minutes: graceMinutes));
    return !now.isBefore(opens) && !now.isAfter(closes);
  }

  static bool isUnclaimed(DateTime start, DateTime now) {
    return now.isAfter(start.add(const Duration(minutes: graceMinutes)));
  }
}
