import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/booking.dart';
import '../services/booking_slots.dart';

class BookingRepository {
  final FirebaseFirestore _firestore;

  BookingRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _firestore.collection('bookings');

  CollectionReference<Map<String, dynamic>> get _spaces =>
      _firestore.collection('spaces');

  String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Please sign in first.');
    }
    return user.uid;
  }

  DateTime _malaysiaTime(DateTime time) =>
      time.toUtc().add(const Duration(hours: 8));

  List<int> _validateTimes(DateTime startTime, DateTime endTime) {
    final slots = BookingSlots.generate(startTime, endTime);

    final start = _malaysiaTime(startTime);
    final end = _malaysiaTime(endTime);
    final now = _malaysiaTime(DateTime.now());

    if (!startTime.isAfter(DateTime.now())) {
      throw Exception('Please select a future booking time.');
    }

    if (start.year != end.year ||
        start.month != end.month ||
        start.day != end.day) {
      throw Exception('Booking must start and end on the same day.');
    }

    final today = DateTime.utc(now.year, now.month, now.day);
    final selected = DateTime.utc(start.year, start.month, start.day);

    if (selected.difference(today).inDays > 30) {
      throw Exception('Bookings can only be made 30 days in advance.');
    }

    return slots;
  }

  DocumentReference<Map<String, dynamic>> _slot(String spaceId, int number) =>
      _spaces.doc(spaceId).collection('slots').doc(number.toString());

  bool _validTable(Map<String, dynamic>? data) {
    return data != null &&
        data['type'] == 'Table' &&
        data['status'] != 'Maintenance';
  }

  Future<bool> checkAvailability({
    required String spaceId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    if (spaceId.trim().isEmpty) {
      throw Exception('Please select a table.');
    }

    final slots = _validateTimes(startTime, endTime);

    final space = await _spaces
        .doc(spaceId)
        .get(const GetOptions(source: Source.server));

    if (!_validTable(space.data())) return false;

    final start = _malaysiaTime(startTime);
    final date =
        '${start.year}'
        '${start.month.toString().padLeft(2, '0')}'
        '${start.day.toString().padLeft(2, '0')}';

    final legacy = await _firestore
        .collection('bookingCalendars')
        .doc('${spaceId}_$date')
        .get(const GetOptions(source: Source.server));

    final reservations = legacy.data()?['reservations'] as List<dynamic>? ?? [];

    for (final item in reservations) {
      final data = Map<String, dynamic>.from(item as Map);
      final existingStart = (data['startTime'] as Timestamp).toDate();
      final existingEnd = (data['endTime'] as Timestamp).toDate();

      if (startTime.isBefore(existingEnd) && endTime.isAfter(existingStart)) {
        return false;
      }
    }

    final snapshots = await Future.wait(
      slots.map(
        (number) =>
            _slot(spaceId, number).get(const GetOptions(source: Source.server)),
      ),
    );

    return snapshots.every((snapshot) => !snapshot.exists);
  }

  Future<String> createBooking({
    required String studentId,
    required String spaceId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    final uid = _uid;

    if (studentId != uid) {
      throw Exception('You can only create your own booking.');
    }

    final slots = _validateTimes(startTime, endTime);

    final available = await checkAvailability(
      spaceId: spaceId,
      startTime: startTime,
      endTime: endTime,
    );

    if (!available) {
      throw Exception('This table is unavailable for the selected time.');
    }

    final booking = _bookings.doc();

    await _firestore.runTransaction<void>((tx) async {
      final profile = await tx.get(_firestore.collection('users').doc(uid));

      final space = await tx.get(_spaces.doc(spaceId));

      final userData = profile.data();
      final spaceData = space.data();

      if (userData == null || userData['role'] != 'student') {
        throw Exception('A valid student profile is required.');
      }

      if (!_validTable(spaceData)) {
        throw Exception('This table is unavailable.');
      }

      for (final number in slots) {
        final snapshot = await tx.get(_slot(spaceId, number));

        if (snapshot.exists) {
          throw Exception('This table has already been reserved.');
        }
      }

      tx.set(booking, {
        'userId': uid,
        'spaceId': spaceId,
        'studentName': userData['name'],
        'matricNumber': userData['matricNo'],
        'spaceName': spaceData!['name'] ?? spaceId,
        'firstSlot': slots.first,
        'slotCount': slots.length,
        'startTime': Timestamp.fromDate(startTime),
        'endTime': Timestamp.fromDate(endTime),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      for (final number in slots) {
        tx.set(_slot(spaceId, number), {
          'bookingId': booking.id,
          'slotNumber': number,
        });
      }
    });

    return booking.id;
  }

  Stream<List<Booking>> getStudentBookings(String studentId) {
    return _bookings.where('userId', isEqualTo: studentId).snapshots().map((
      snapshot,
    ) {
      final bookings = snapshot.docs
          .map((doc) => Booking.fromMap(doc.id, doc.data()))
          .toList();

      bookings.sort((a, b) => b.startTime.compareTo(a.startTime));

      return bookings;
    });
  }

  Future<Booking?> getBooking(String bookingId) async {
    final snapshot = await _bookings.doc(bookingId).get();
    final data = snapshot.data();

    if (!snapshot.exists || data == null) return null;

    return Booking.fromMap(snapshot.id, data);
  }

  void _deleteSlots(Transaction tx, Map<String, dynamic> data) {
    final first = data['firstSlot'];
    final count = data['slotCount'];
    final spaceId = data['spaceId'];

    if (first is! int ||
        count is! int ||
        count < 1 ||
        count > 4 ||
        spaceId is! String) {
      throw Exception('This booking requires administrator assistance.');
    }

    for (var i = 0; i < count; i++) {
      tx.delete(_slot(spaceId, first + i));
    }
  }

  Future<void> cancelBooking({
    required String bookingId,
    required String studentId,
  }) async {
    final uid = _uid;

    if (studentId != uid) {
      throw Exception('You can only cancel your own booking.');
    }

    final ref = _bookings.doc(bookingId);

    await _firestore.runTransaction<void>((tx) async {
      final snapshot = await tx.get(ref);
      final data = snapshot.data();

      if (data == null || data['userId'] != uid) {
        throw Exception('Booking not found.');
      }

      if (!['pending', 'confirmed'].contains(data['status'])) {
        throw Exception('This booking cannot be cancelled.');
      }

      final start = (data['startTime'] as Timestamp).toDate();

      if (!DateTime.now().isBefore(start)) {
        throw Exception('This booking has already started.');
      }

      tx.update(ref, {
        'status': 'cancelled',
        'cancelledBy': uid,
        'cancelledAt': FieldValue.serverTimestamp(),
      });

      _deleteSlots(tx, data);
    });
  }

  Future<String> reviewBooking({
    required String bookingId,
    required String action,
  }) async {
    final uid = _uid;

    if (action != 'approve' && action != 'reject') {
      throw Exception('Invalid booking action.');
    }

    final ref = _bookings.doc(bookingId);

    await _firestore.runTransaction<void>((tx) async {
      final profile = await tx.get(_firestore.collection('users').doc(uid));

      final snapshot = await tx.get(ref);
      final data = snapshot.data();

      if (profile.data()?['role'] != 'secretariat') {
        throw Exception('Secretariat access is required.');
      }

      if (data == null || data['status'] != 'pending') {
        throw Exception('This booking is no longer pending.');
      }

      if (action == 'approve') {
        final space = await tx.get(_spaces.doc(data['spaceId'] as String));

        if (!_validTable(space.data())) {
          throw Exception('This table is unavailable.');
        }

        final start = (data['startTime'] as Timestamp).toDate();

        if (!DateTime.now().isBefore(start)) {
          throw Exception('This booking has already started.');
        }
      }

      tx.update(ref, {
        'status': action == 'approve' ? 'confirmed' : 'rejected',
        'reviewedBy': uid,
        'reviewedAt': FieldValue.serverTimestamp(),
      });

      if (action == 'reject') {
        _deleteSlots(tx, data);
      }

      final approved = action == 'approve';
      final notification = _firestore.collection('notifications').doc();

      tx.set(notification, {
        'userId': data['userId'],
        'bookingId': bookingId,
        'type': approved ? 'approved' : 'rejected',
        'title': approved ? 'Booking approved' : 'Booking rejected',
        'body': approved
            ? 'Your table booking has been approved by the Secretariat.'
            : 'Your table booking has been rejected by the Secretariat.',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return action == 'approve'
        ? 'Booking approved successfully.'
        : 'Booking rejected successfully.';
  }
}
