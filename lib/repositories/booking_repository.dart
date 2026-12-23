import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/booking.dart';

class BookingRepository {
  final FirebaseFirestore _firestore;

  BookingRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // Firebase collections
  CollectionReference<Map<String, dynamic>> get _bookings =>
      _firestore.collection('bookings');

  CollectionReference<Map<String, dynamic>> get _bookingCalendars =>
      _firestore.collection('bookingCalendars');

  // Generate a date-based calendar ID
  String _calendarId(String spaceId, DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '${spaceId}_$year$month$day';
  }

  // Check whether two booking periods overlap
  bool _isOverlapping(
    DateTime newStart,
    DateTime newEnd,
    DateTime existingStart,
    DateTime existingEnd,
  ) {
    return newStart.isBefore(existingEnd) &&
        newEnd.isAfter(existingStart);
  }

  Future<bool> checkAvailability({
    required String spaceId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {

  // Validate booking information
    if (spaceId.trim().isEmpty) {
      throw Exception('Please select a table.');
    }

    if (!endTime.isAfter(startTime)) {
      throw Exception(
        'End time must be later than start time.',
      );
    }

    if (!startTime.isAfter(DateTime.now())) {
      throw Exception(
        'Please select a future booking time.',
      );
    }

    if (startTime.year != endTime.year ||
        startTime.month != endTime.month ||
        startTime.day != endTime.day) {
      throw Exception(
        'Booking must start and end on the same day.',
      );
    }

    // Retrieve selected space
    final spaceSnapshot = await _firestore
        .collection('spaces')
        .doc(spaceId)
        .get();

    if (!spaceSnapshot.exists) {
      throw Exception('Selected table does not exist.');
    }

    final spaceData = spaceSnapshot.data()!;

    if (spaceData['type'] != 'Table') {
      throw Exception('The selected space is not a table.');
    }

    if (spaceData['status'] == 'Maintenance') {
      return false;
    }

    // Generate the same calendar ID used by createBooking()
    final calendarId = _calendarId(
      spaceId,
      startTime,
    );

    final calendarSnapshot = await _bookingCalendars
        .doc(calendarId)
        .get();

    // No reservations recorded for this date
    if (!calendarSnapshot.exists) {
      return true;
    }

    final calendarData = calendarSnapshot.data();

    final reservations =
        calendarData?['reservations'] as List<dynamic>? ?? [];

    // Check for overlapping booking times
    for (final item in reservations) {

      final reservation = Map<String, dynamic>.from(
        item as Map,
      );

      final existingStart =
          (reservation['startTime'] as Timestamp).toDate();

      final existingEnd =
          (reservation['endTime'] as Timestamp).toDate();

      final overlaps = _isOverlapping(
        startTime,
        endTime,
        existingStart,
        existingEnd,
      );

      if (overlaps) {
        return false;
      }
    }

    return true;
  }

  Future<String> createBooking({
    required String studentId,
    required String spaceId,
    required DateTime startTime,
    required DateTime endTime,
    bool requiresApproval = false,
  }) async {

  // Validate the booking details.
  if (spaceId.trim().isEmpty) {
    throw Exception('Please select a table or room.');
  }

  if (!endTime.isAfter(startTime)) {
    throw Exception('End time must be after start time.');
  }

  if (!startTime.isAfter(DateTime.now())) {
    throw Exception('Please select a future booking time.');
  }

  try {
    // Call the secure Firebase Cloud Function.
    final callable = FirebaseFunctions.instance
        .httpsCallable('createBooking');

    final result = await callable.call<Map<String, dynamic>>({
      'spaceId': spaceId,
      'startTime': startTime.toUtc().toIso8601String(),
      'endTime': endTime.toUtc().toIso8601String(),
    });

    // Read the backend response.
    final data = result.data;

    if (data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Unable to create booking.',
      );
    }

    final bookingId = data['bookingId'];

    if (bookingId is! String || bookingId.isEmpty) {
      throw Exception(
        'Firebase did not return a valid booking ID.',
      );
    }

    return bookingId;
  } on FirebaseFunctionsException catch (e) {
    throw Exception(
      e.message ?? 'Booking failed: ${e.code}',
    );
  }
  }

  Stream<List<Booking>> getStudentBookings(
    String studentId,
  ) {

    return _bookings
        .where('userId', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
        .snapshots()
        .map((snapshot) {

          final bookings = snapshot.docs.map((doc) {
          return Booking.fromMap(
            doc.id,
            doc.data(),
          );
        }).toList();

        bookings.sort(
          (a, b) => b.startTime.compareTo(a.startTime),
        );

        return bookings;
      });
    }

    Future<Booking?> getBooking(String bookingId) async {

      final snapshot = await _bookings.doc(bookingId).get();

      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }

      return Booking.fromMap(
        snapshot.id,
        snapshot.data()!,
      );
    }

    Future<void> cancelBooking({
      required String bookingId,
      required String studentId,
    }) async {
      if (bookingId.trim().isEmpty) {
        throw Exception('Booking ID is required.');
      }

      try {
        final callable = FirebaseFunctions.instance
            .httpsCallable('cancelBooking');

        final result =
            await callable.call<Map<String, dynamic>>({
          'bookingId': bookingId,
        });

        final data = result.data;

        if (data['success'] != true) {
          throw Exception(
          data['message'] ?? 'Unable to cancel booking.',
        );
      }
    } on FirebaseFunctionsException catch (e) {
      throw Exception(
        e.message ?? 'Cancellation failed: ${e.code}',
      );
    }
  }

  Future<String> reviewBooking({
    required String bookingId,
    required String action,
  }) async {

    if (bookingId.trim().isEmpty) {
      throw Exception('Booking ID is required.');
    }

    if (action != 'approve' && action != 'reject') {
      throw Exception('Invalid booking action.');
    }

    try {

      // Connect to the Cloud Function
      final callable = FirebaseFunctions.instance
          .httpsCallable('reviewBooking');

      // Send booking information to Firebase
      final result = await callable.call<Map<String, dynamic>>({
        'bookingId': bookingId,
        'action': action,
      });

      // Read the response
      final data = result.data;

      if (data['success'] == true) {
        return data['message'] as String? ??
            'Booking reviewed successfully.';
      }

      throw Exception(
        data['message'] ?? 'Unable to review booking.',
      );

    } on FirebaseFunctionsException catch (e) {

      throw Exception(
        e.message ?? 'Firebase Function error: ${e.code}',
      );

    } catch (e) {

      rethrow;
    }
  }
}
