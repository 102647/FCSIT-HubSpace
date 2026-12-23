import '../services/booking_rules.dart';

import 'package:flutter/foundation.dart';

import '../models/entrance_record.dart';
import '../repositories/entrance_repository.dart';

class EntranceProvider extends ChangeNotifier {
  final BaseEntranceRepository _repository;

  EntranceProvider({BaseEntranceRepository? repository})
    : _repository = repository ?? FirestoreEntranceRepository();

  bool _isLoading = false;
  String? _errorMessage;
  String _lastQuery = '';
  VerifiableBooking? _matchedBooking;
  EntranceRecord? _lastVerificationResult;
  bool _hasSearched = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get lastQuery => _lastQuery;
  VerifiableBooking? get matchedBooking => _matchedBooking;
  EntranceRecord? get lastVerificationResult => _lastVerificationResult;
  bool get hasSearched => _hasSearched;

  Stream<List<EntranceRecord>> get recentEntryChecksStream =>
      _repository.watchRecentEntryChecks();

  /// Evaluates whether the matched booking satisfies FCSIT Hub entrance rules:
  /// 1. Must exist and have status == 'confirmed'
  /// 2. Current time must be within 15 minutes before startTime up to endTime
  String? validateBookingForEntry(VerifiableBooking? booking, {DateTime? now}) {
    if (booking == null) {
      return 'No matching booking found for this Matric Number or Booking ID.';
    }
    if (booking.status == 'checkedIn') {
      return 'This booking has already been checked in.';
    }
    if (booking.status != 'confirmed') {
      return 'Booking status is "${booking.status}". Only approved bookings may enter.';
    }

    final currentTime = now ?? DateTime.now();
    final earliestEntry = booking.startTime.subtract(
      const Duration(minutes: 15),
    );

    if (currentTime.isBefore(earliestEntry)) {
      return 'Too early for check-in. Entry opens 15 minutes before the scheduled slot.';
    }
    if (!BookingRules.canCheckIn(booking.startTime, currentTime)) {
      return 'Check-in is only allowed from 15 minutes before '
          'until 15 minutes after the booking starts.';
    }

    if (!currentTime.isBefore(booking.endTime)) {
      return 'Booking slot has already expired.';
    }
    return null; // Valid for entry!
  }

  /// Searches for a student's booking by Matric Number or Booking ID.
  Future<void> lookupStudentOrBooking(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Please enter a student Matric Number or Booking ID.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _lastVerificationResult = null;
    _lastQuery = trimmed;
    notifyListeners();

    try {
      _matchedBooking = await _repository.findBookingByQuery(trimmed);
      _hasSearched = true;
    } catch (e) {
      _errorMessage = 'Failed to verify booking: $e';
      _matchedBooking = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Grants or denies entrance and writes an audit record to `entryChecks`.
  Future<bool> submitDecision({
    required bool grantAccess,
    required String verifiedByUid,
    required String verifiedByName,
    String? customReason,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final booking = _matchedBooking;

      if (grantAccess) {
        final validationError = validateBookingForEntry(booking);
        if (validationError != null) {
          _errorMessage = validationError;
          return false;
        }
      }

      final status = grantAccess
          ? EntranceVerificationStatus.granted
          : EntranceVerificationStatus.denied;

      final defaultReason = grantAccess
          ? 'Valid approved booking verified at Hub entrance.'
          : (validateBookingForEntry(booking) ??
                'Access denied by Secretariat.');

      final record = await _repository.recordVerification(
        matricNumber: booking?.matricNumber ?? _lastQuery.toUpperCase(),
        studentName: booking?.studentName ?? 'Unregistered / Walk-in',
        bookingId: booking?.bookingId,
        spaceId: booking?.spaceId,
        spaceName: booking?.spaceName,
        status: status,
        reason: (customReason != null && customReason.trim().isNotEmpty)
            ? customReason.trim()
            : defaultReason,
        verifiedByUid: verifiedByUid,
        verifiedByName: verifiedByName,
      );

      _lastVerificationResult = record;
      if (grantAccess && booking != null) {
        _matchedBooking = VerifiableBooking(
          bookingId: booking.bookingId,
          matricNumber: booking.matricNumber,
          studentName: booking.studentName,
          spaceId: booking.spaceId,
          spaceName: booking.spaceName,
          status: 'checkedIn',
          startTime: booking.startTime,
          endTime: booking.endTime,
        );
      }
      return true;
    } catch (e) {
      _errorMessage = 'Could not log entrance decision: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _lastQuery = '';
    _matchedBooking = null;
    _lastVerificationResult = null;
    _errorMessage = null;
    _hasSearched = false;
    notifyListeners();
  }
}
