class BookingSlots {
  BookingSlots._();

  static const int slotMinutes = 30;
  static const int maxSlots = 4;
  static const int slotMilliseconds = 1800000;

  static List<int> generate(DateTime startTime, DateTime endTime) {
    final start = startTime.toUtc();
    final end = endTime.toUtc();

    final startMillis = start.millisecondsSinceEpoch;
    final endMillis = end.millisecondsSinceEpoch;

    if (start.microsecond != 0 ||
        end.microsecond != 0 ||
        startMillis % slotMilliseconds != 0 ||
        endMillis % slotMilliseconds != 0) {
      throw ArgumentError('Booking times must align with 30-minute intervals.');
    }

    final count = (endMillis - startMillis) ~/ slotMilliseconds;

    if (count < 1 || count > maxSlots) {
      throw ArgumentError('Booking must be between 30 minutes and 2 hours.');
    }

    return List<int>.unmodifiable(
      List.generate(count, (index) => startMillis ~/ slotMilliseconds + index),
    );
  }
}
