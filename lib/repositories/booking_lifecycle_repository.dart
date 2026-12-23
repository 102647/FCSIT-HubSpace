import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking_status.dart';
import '../services/booking_rules.dart';

/// Thrown for expected problems; [message] is safe to show to the user.
class BookingLifecycleException implements Exception {
  BookingLifecycleException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Small read model for the check-in screen.
class BookingSummary {
  const BookingSummary({
    required this.id,
    required this.spaceLabel,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  final String id;
  final String spaceLabel;
  final DateTime startTime;
  final DateTime endTime;
  final BookingStatus status;

  factory BookingSummary.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    return BookingSummary(
      id: doc.id,
      spaceLabel: (d['spaceName'] ?? d['spaceId'] ?? 'Space').toString(),
      startTime: (d['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endTime: (d['endTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: BookingStatus.fromString(d['status'] as String?),
    );
  }
}

/// FR-05: check-in, check-out and automatic release of unclaimed bookings.
/// Works on the `bookings` collection created by FR-04.
class BookingLifecycleRepository {
  BookingLifecycleRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection('bookings');
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection('notifications');

  Stream<List<BookingSummary>> watchMine(String userId) {
    return _bookings.where('userId', isEqualTo: userId).snapshots().map((s) {
      final list = s.docs.map(BookingSummary.fromDoc).toList();
      list.sort((a, b) => a.startTime.compareTo(b.startTime));
      return list;
    });
  }

  Future<void> checkIn(String bookingId) async {
    final ref = _bookings.doc(bookingId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();
      if (!snap.exists || data == null) {
        throw BookingLifecycleException('Booking not found.');
      }
      final status = BookingStatus.fromString(data['status'] as String?);
      if (status == BookingStatus.checkedIn) {
        throw BookingLifecycleException('You are already checked in.');
      }
      if (status == BookingStatus.released) {
        throw BookingLifecycleException(
          'This booking was released because it was not checked in on time.',
        );
      }
      if (status != BookingStatus.confirmed) {
        throw BookingLifecycleException(
          'This booking cannot be checked in yet.',
        );
      }
      final start = (data['startTime'] as Timestamp?)?.toDate();
      if (start == null) {
        throw BookingLifecycleException('Booking has no start time.');
      }
      if (!BookingRules.canCheckIn(start, DateTime.now())) {
        throw BookingLifecycleException(
          'Check-in opens ${BookingRules.earlyCheckInMinutes} minutes before '
          'your start time and closes ${BookingRules.graceMinutes} minutes after.',
        );
      }
      tx.update(ref, {
        'status': BookingStatus.checkedIn.value,
        'checkedInAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> checkOut(String bookingId) async {
    final ref = _bookings.doc(bookingId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();
      if (!snap.exists || data == null) {
        throw BookingLifecycleException('Booking not found.');
      }
      final status = BookingStatus.fromString(data['status'] as String?);
      if (status != BookingStatus.checkedIn) {
        throw BookingLifecycleException('You need to check in first.');
      }
      tx.update(ref, {
        'status': BookingStatus.checkedOut.value,
        'checkedOutAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Releases confirmed bookings that were not checked in within the grace
  /// period and notifies the student. Pass [userId] for a student's own
  /// bookings, or null (secretariat) for all. Returns how many were released.
  /// Runs inside the app because scheduled Cloud Functions need the paid plan.
  Future<int> releaseUnclaimed({String? userId}) async {
    Query<Map<String, dynamic>> query = _bookings.where(
      'status',
      isEqualTo: BookingStatus.confirmed.value,
    );

    if (userId != null) {
      query = query.where('userId', isEqualTo: userId);
    }

    final snapshot = await query.get(const GetOptions(source: Source.server));

    var count = 0;

    for (final booking in snapshot.docs) {
      final initialStart = (booking.data()['startTime'] as Timestamp?)
          ?.toDate();

      if (initialStart == null ||
          !BookingRules.isUnclaimed(initialStart, DateTime.now())) {
        continue;
      }

      final notification = _notifications.doc();

      final released = await _db.runTransaction<bool>((tx) async {
        final current = await tx.get(booking.reference);
        final data = current.data();

        if (data == null || data['status'] != BookingStatus.confirmed.value) {
          return false;
        }

        final start = (data['startTime'] as Timestamp?)?.toDate();

        if (start == null || !BookingRules.isUnclaimed(start, DateTime.now())) {
          return false;
        }

        final first = data['firstSlot'];
        final slotCount = data['slotCount'];
        final spaceId = data['spaceId'];

        if (first is! int ||
            slotCount is! int ||
            slotCount < 1 ||
            slotCount > 4 ||
            spaceId is! String) {
          return false;
        }

        final slots = _db.collection('spaces').doc(spaceId).collection('slots');

        final slotRefs = <DocumentReference<Map<String, dynamic>>>[];

        for (var i = 0; i < slotCount; i++) {
          final ref = slots.doc((first + i).toString());
          final slot = await tx.get(ref);

          if (!slot.exists || slot.data()?['bookingId'] != booking.id) {
            return false;
          }

          slotRefs.add(ref);
        }

        tx.update(booking.reference, {
          'status': BookingStatus.released.value,
          'releasedAt': FieldValue.serverTimestamp(),
        });

        for (final ref in slotRefs) {
          tx.delete(ref);
        }

        tx.set(notification, {
          'userId': data['userId'],
          'bookingId': booking.id,
          'type': 'released',
          'title': 'Booking released',
          'body':
              'Your booking was released because you did not check in '
              'within ${BookingRules.graceMinutes} minutes of the start time.',
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });

        return true;
      });

      if (released) count++;
    }

    return count;
  }
}
