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
      if (booking.status == 'approved') return booking;
    }
    return candidates.first;
  }

  /// Writes an immutable audit log to `entryChecks` and marks approved bookings
  /// as `checked_in` inside a batched Firestore write.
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
    final batch = _firestore.batch();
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

    batch.set(logDoc, record.toMap());

    if (status == EntranceVerificationStatus.granted &&
        bookingId != null &&
        bookingId.isNotEmpty) {
      final bookingDoc = _firestore.collection('bookings').doc(bookingId);
      batch.update(bookingDoc, {
        'status': 'checked_in',
        'checkedInAt': FieldValue.serverTimestamp(),
        'verifiedByUid': verifiedByUid,
      });
    }

    await batch.commit();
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
