import 'package:flutter_test/flutter_test.dart';
import 'package:fcsit_hubspace/services/booking_slots.dart';

void main() {
  final start = DateTime.utc(2027, 1, 1, 2);

  test('generates one 30-minute slot', () {
    final slots = BookingSlots.generate(
      start,
      start.add(const Duration(minutes: 30)),
    );
    expect(slots.length, 1);
  });

  test('generates three consecutive slots for 90 minutes', () {
    final slots = BookingSlots.generate(
      start,
      start.add(const Duration(minutes: 90)),
    );
    expect(slots.length, 3);
    expect(slots[1], slots[0] + 1);
    expect(slots[2], slots[0] + 2);
  });

  test('allows a maximum of four slots', () {
    final slots = BookingSlots.generate(
      start,
      start.add(const Duration(hours: 2)),
    );
    expect(slots.length, 4);
  });

  test('rejects bookings longer than two hours', () {
    expect(
      () =>
          BookingSlots.generate(start, start.add(const Duration(minutes: 150))),
      throwsArgumentError,
    );
  });

  test('rejects unaligned booking times', () {
    expect(
      () => BookingSlots.generate(
        start.add(const Duration(minutes: 10)),
        start.add(const Duration(minutes: 40)),
      ),
      throwsArgumentError,
    );
  });

  test('overlapping bookings share slot identifiers', () {
    final first = BookingSlots.generate(
      start,
      start.add(const Duration(minutes: 90)),
    );
    final second = BookingSlots.generate(
      start.add(const Duration(minutes: 30)),
      start.add(const Duration(minutes: 120)),
    );
    expect(first.toSet().intersection(second.toSet()).length, 2);
  });

  test('adjacent bookings do not share slots', () {
    final first = BookingSlots.generate(
      start,
      start.add(const Duration(minutes: 30)),
    );
    final second = BookingSlots.generate(
      start.add(const Duration(minutes: 30)),
      start.add(const Duration(minutes: 60)),
    );
    expect(first.toSet().intersection(second.toSet()), isEmpty);
  });

  test('rejects zero duration', () {
    expect(() => BookingSlots.generate(start, start), throwsArgumentError);
  });

  test('same instant generates the same slot across time zones', () {
    final localStart = DateTime.parse('2027-01-01T10:00:00+08:00');
    expect(
      BookingSlots.generate(
        localStart,
        localStart.add(const Duration(minutes: 30)),
      ),
      BookingSlots.generate(start, start.add(const Duration(minutes: 30))),
    );
  });
}
