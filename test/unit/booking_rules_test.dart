import 'package:fcsit_hubspace/services/booking_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 12, 20, 14, 0);

  group('BookingRules.canCheckIn', () {
    test('is false more than 15 minutes before the start', () {
      expect(
        BookingRules.canCheckIn(start, DateTime(2026, 12, 20, 13, 44)),
        isFalse,
      );
    });

    test('is true from 15 minutes before the start', () {
      expect(
        BookingRules.canCheckIn(start, DateTime(2026, 12, 20, 13, 45)),
        isTrue,
      );
    });

    test('is true at the end of the 15 minute grace period', () {
      expect(
        BookingRules.canCheckIn(start, DateTime(2026, 12, 20, 14, 15)),
        isTrue,
      );
    });

    test('is false after the grace period', () {
      expect(
        BookingRules.canCheckIn(start, DateTime(2026, 12, 20, 14, 16)),
        isFalse,
      );
    });
  });

  group('BookingRules.isUnclaimed', () {
    test('is false during the grace period', () {
      expect(
        BookingRules.isUnclaimed(start, DateTime(2026, 12, 20, 14, 10)),
        isFalse,
      );
    });

    test('is true after the grace period', () {
      expect(
        BookingRules.isUnclaimed(start, DateTime(2026, 12, 20, 14, 16)),
        isTrue,
      );
    });
  });
}
