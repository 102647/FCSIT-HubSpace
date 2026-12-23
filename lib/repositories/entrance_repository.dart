import '../services/booking_rules.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/entrance_record.dart';

/// Contract for entrance verification data access so UI and providers
/// can be tested independently of live Firebase services.
abstract class BaseEntranceRepository {
  Future<VerifiableBooking?> findBookingByQuery(String query);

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
  });

  Stream<List<EntranceRecord>> watchRecentEntryChecks({int limit = 20});
}

class FirestoreEntranceRepository implements BaseEntranceRepository {
  final FirebaseFirestore _firestore;

  FirestoreEntranceRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Looks up a booking either by exact document Booking ID or by Student Matric Number.
  @override
  Future<VerifiableBooking?> findBookingByQuery(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return null;

    final bookingsRef = _firestore.collection('bookings');

    // 1. Check direct Booking ID match first
    final docSnap = await bookingsRef.doc(normalized).get();
    if (docSnap.exists && docSnap.data() != null) {
      return VerifiableBooking.fromMap(docSnap.id, docSnap.data()!);
    }

    // 2. Otherwise search by uppercase Matric Number
    final querySnap = await bookingsRef
        .where('matricNumber', isEqualTo: normalized.toUpperCase())
        .limit(5)
        .get();

    if (querySnap.docs.isEmpty) return null;

    final candidates = querySnap.docs
        .map((d) => VerifiableBooking.fromMap(d.id, d.data()))
        .toList();

    for (final booking in candidates) {
      if (booking.status == 'confirmed') return booking;
    }
    return candidates.first;
  }

  /// Writes an immutable audit log to `entryChecks` and marks approved bookings
  /// as `checkedIn` inside a Firestore transaction.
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
    final logDoc = _firestore.collection('entryChecks').doc();

    final record = EntranceRecord(
      id: logDoc.id,
      matricNumber: matricNumber.trim().toUpperCase(),
      studentName: studentName.trim().isEmpty
          ? 'Unknown Student'
          : studentName.trim(),
      bookingId: bookingId,
      spaceId: spaceId,
      spaceName: spaceName,
      status: status,
      reason: reason,
      verifiedByUid: verifiedByUid,
      verifiedByName: verifiedByName,
      checkedAt: DateTime.now(),
    );

    await _firestore.runTransaction<void>((transaction) async {
      if (status == EntranceVerificationStatus.granted) {
        if (bookingId == null || bookingId.isEmpty) {
          throw StateError('A confirmed booking is required for entrance.');
        }

        final bookingDoc = _firestore.collection('bookings').doc(bookingId);
        final snapshot = await transaction.get(bookingDoc);
        final data = snapshot.data();

        if (!snapshot.exists || data == null) {
          throw StateError('Booking no longer exists.');
        }

        if (data['status'] != 'confirmed') {
          throw StateError('Only confirmed bookings may enter.');
        }

        final startTime = (data['startTime'] as Timestamp).toDate();
        final endTime = (data['endTime'] as Timestamp).toDate();
        final now = DateTime.now();

        if (!BookingRules.canCheckIn(startTime, now) ||
            !now.isBefore(endTime)) {
          throw StateError('Booking is outside the valid entrance time.');
        }

        transaction.update(bookingDoc, {
          'status': 'checkedIn',
          'checkedInAt': FieldValue.serverTimestamp(),
          'verifiedByUid': verifiedByUid,
          'entryCheckId': logDoc.id,
        });
      }

      transaction.set(logDoc, {
        ...record.toMap(),
        'checkedAt': FieldValue.serverTimestamp(),
      });
    });
    return record;
  }

  @override
  Stream<List<EntranceRecord>> watchRecentEntryChecks({int limit = 20}) {
    return _firestore
        .collection('entryChecks')
        .orderBy('checkedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => EntranceRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }
}
