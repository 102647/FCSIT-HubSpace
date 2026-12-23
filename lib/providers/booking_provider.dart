import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/booking.dart';
import '../models/booking_status.dart';

import '../repositories/booking_repository.dart';

class BookingProvider extends ChangeNotifier {
  // Connect to the booking repository
  final BookingRepository _bookingRepository;

  BookingProvider({BookingRepository? bookingRepository})
    : _bookingRepository = bookingRepository ?? BookingRepository();

  // Booking list
  List<Booking> _bookings = [];

  // Loading status
  bool _isLoading = false;

  // Error message
  String? _errorMessage;

  // Success message
  String? _successMessage;

  // Booking stream subscription
  StreamSubscription<List<Booking>>? _bookingSubscription;

  // Getters
  List<Booking> get bookings => List.unmodifiable(_bookings);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  String? get successMessage => _successMessage;

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  Future<bool> checkAvailability({
    required String spaceId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    _errorMessage = null;
    _successMessage = null;

    try {
      final available = await _bookingRepository.checkAvailability(
        spaceId: spaceId,
        startTime: startTime,
        endTime: endTime,
      );

      if (available) {
        _successMessage = 'This table is available for the selected time!';
      } else {
        _errorMessage = 'This table is unavailable for the selected time.';
      }

      notifyListeners();

      return available;
    } catch (e) {
      _errorMessage = e.toString();

      notifyListeners();

      return false;
    }
  }

  Future<bool> createBooking({
    required String studentId,
    required String spaceId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;

    notifyListeners();

    try {
      await _bookingRepository.createBooking(
        studentId: studentId,
        spaceId: spaceId,
        startTime: startTime,
        endTime: endTime,
      );

      _successMessage = 'Table booking submitted for Secretariat approval!';

      return true;
    } catch (e) {
      _errorMessage = e.toString();

      return false;
    } finally {
      _isLoading = false;

      notifyListeners();
    }
  }

  void loadStudentBookings(String studentId) {
    // Stop listening to the previous user's bookings
    _bookingSubscription?.cancel();

    _bookings = [];
    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    _bookingSubscription = _bookingRepository
        .getStudentBookings(studentId)
        .listen(
          (bookings) {
            _bookings = bookings;

            _isLoading = false;

            notifyListeners();
          },

          onError: (Object error) {
            _errorMessage = error.toString();

            _isLoading = false;

            notifyListeners();
          },
        );
  }

  Future<bool> cancelBooking({
    required String bookingId,
    required String studentId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;

    notifyListeners();

    try {
      await _bookingRepository.cancelBooking(
        bookingId: bookingId,
        studentId: studentId,
      );

      _successMessage = 'Booking cancelled successfully!';

      return true;
    } catch (e) {
      _errorMessage = e.toString();

      return false;
    } finally {
      _isLoading = false;

      notifyListeners();
    }
  }

  Future<bool> reviewBooking({
    required String bookingId,
    required String action,
  }) async {
    // Prevent submitting multiple requests
    if (_isLoading) {
      return false;
    }

    // Start loading
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;

    notifyListeners();

    try {
      // Call repository to review booking
      final message = await _bookingRepository.reviewBooking(
        bookingId: bookingId,
        action: action,
      );

      // Store success message
      _successMessage = message;

      return true;
    } catch (e) {
      // Store error message
      _errorMessage = e.toString();

      return false;
    } finally {
      // Stop loading
      _isLoading = false;

      notifyListeners();
    }
  }

  List<Booking> get upcomingBookings {
    final now = DateTime.now();

    return _bookings.where((booking) {
      return booking.endTime.isAfter(now) &&
          (booking.status == BookingStatus.confirmed ||
              booking.status == BookingStatus.pending ||
              booking.status == BookingStatus.checkedIn);
    }).toList();
  }

  List<Booking> get pastBookings {
    final now = DateTime.now();

    return _bookings.where((booking) {
      return booking.endTime.isBefore(now) ||
          booking.status == BookingStatus.cancelled ||
          booking.status == BookingStatus.rejected ||
          booking.status == BookingStatus.completed ||
          booking.status == BookingStatus.checkedOut ||
          booking.status == BookingStatus.released;
    }).toList();
  }

  @override
  void dispose() {
    _bookingSubscription?.cancel();

    super.dispose();
  }
}
