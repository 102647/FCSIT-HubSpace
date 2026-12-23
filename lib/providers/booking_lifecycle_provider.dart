import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../repositories/booking_lifecycle_repository.dart';

class BookingLifecycleProvider extends ChangeNotifier {
  BookingLifecycleProvider(this._repo);

  final BookingLifecycleRepository _repo;

  bool _isBusy = false;
  String? _error;

  bool get isBusy => _isBusy;
  String? get error => _error;

  Stream<List<BookingSummary>> watchMine(String userId) =>
      _repo.watchMine(userId);

  Future<bool> checkIn(String bookingId) =>
      _run(() => _repo.checkIn(bookingId));

  Future<bool> checkOut(String bookingId) =>
      _run(() => _repo.checkOut(bookingId));

  /// Returns how many bookings were released (0 if none or on error).
  Future<int> releaseUnclaimed({String? userId}) async {
    try {
      return await _repo.releaseUnclaimed(userId: userId);
    } on FirebaseException catch (e) {
      debugPrint('Release failed: ${e.code} - ${e.message}');
      return 0;
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on BookingLifecycleException catch (e) {
      _error = e.message;
      return false;
    } on FirebaseException catch (e) {
      debugPrint('Booking action failed: ${e.code} - ${e.message}');
      _error = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
