import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fcsit_hubspace/models/entrance_record.dart';
import 'package:fcsit_hubspace/providers/entrance_provider.dart';
import 'package:fcsit_hubspace/repositories/entrance_repository.dart';

class FakeEntranceRepository implements BaseEntranceRepository {
  final Map<String, VerifiableBooking> bookings = {};
  final List<EntranceRecord> logs = [];
  final _controller = StreamController<List<EntranceRecord>>.broadcast();

  @override
  Future<VerifiableBooking?> findBookingByQuery(String query) async {
    final normalized = query.trim().toUpperCase();
    if (bookings.containsKey(normalized)) return bookings[normalized];
    for (final b in bookings.values) {
      if (b.matricNumber.toUpperCase() == normalized) return b;
    }
    return null;
  }

  @override
  Future<EntranceRecord> recordVerification({
    required String matricNumber,
    required String studentName,
    String? bookingId,
    String? spaceId,
    String? spaceName,
    required EntranceVerificationStatus status,
    required String reason,
    required String verifiedByUid,
    required String verifiedByName,
  }) async {
    final record = EntranceRecord(
      id: 'log_${logs.length + 1}',
      matricNumber: matricNumber.toUpperCase(),
      studentName: studentName,
      bookingId: bookingId,
      spaceId: spaceId,
      spaceName: spaceName,
      status: status,
      reason: reason,
      verifiedByUid: verifiedByUid,
      verifiedByName: verifiedByName,
      checkedAt: DateTime.now(),
    );
    logs.insert(0, record);
    _controller.add(List.unmodifiable(logs));
    return record;
  }

  @override
  Stream<List<EntranceRecord>> watchRecentEntryChecks({int limit = 20}) async* {
    yield List.unmodifiable(logs);
    yield* _controller.stream;
  }
}

void main() {
  group('EntranceProvider FR-02 Verification Logic', () {
    late FakeEntranceRepository fakeRepo;
    late EntranceProvider provider;

    setUp(() {
      fakeRepo = FakeEntranceRepository();
      provider = EntranceProvider(repository: fakeRepo);
    });

    test('validates confirmed booking within check-in window as eligible', () {
      final now = DateTime(2026, 12, 16, 10, 0);
      final booking = VerifiableBooking(
        bookingId: 'BK-001',
        matricNumber: '102647',
        studentName: 'Dhika Danisha',
        spaceId: 'SP-01',
        spaceName: 'Discussion Pod A',
        status: 'confirmed',
        startTime: DateTime(2026, 12, 16, 10, 10),
        endTime: DateTime(2026, 12, 16, 12, 0),
      );

      expect(provider.validateBookingForEntry(booking, now: now), isNull);
    });

    test('rejects unapproved or already checked-in bookings', () {
      final now = DateTime(2026, 12, 16, 10, 30);
      final pendingBooking = VerifiableBooking(
        bookingId: 'BK-002',
        matricNumber: '102648',
        studentName: 'Ahmad',
        spaceId: 'SP-02',
        spaceName: 'Focus Desk 2',
        status: 'pending',
        startTime: DateTime(2026, 12, 16, 10, 0),
        endTime: DateTime(2026, 12, 16, 12, 0),
      );

      final issue = provider.validateBookingForEntry(pendingBooking, now: now);
      expect(issue, contains('pending'));
    });

    test(
      'lookup and grant decision records log and updates matched booking',
      () async {
        fakeRepo.bookings['BK-100'] = VerifiableBooking(
          bookingId: 'BK-100',
          matricNumber: '102647',
          studentName: 'Dhika Danisha',
          spaceId: 'SP-01',
          spaceName: 'Discussion Pod A',
          status: 'confirmed',
          startTime: DateTime.now().subtract(const Duration(minutes: 5)),
          endTime: DateTime.now().add(const Duration(hours: 1)),
        );

        await provider.lookupStudentOrBooking('102647');
        expect(provider.matchedBooking?.bookingId, 'BK-100');

        final ok = await provider.submitDecision(
          grantAccess: true,
          verifiedByUid: 'sec_01',
          verifiedByName: 'Secretariat Ali',
        );

        expect(ok, isTrue);
        expect(provider.matchedBooking?.status, 'checkedIn');
        expect(fakeRepo.logs.length, 1);
        expect(fakeRepo.logs.first.status, EntranceVerificationStatus.granted);
      },
    );
  });
}
