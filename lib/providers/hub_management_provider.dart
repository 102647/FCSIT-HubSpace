<<<<<<< HEAD
import 'package:flutter/foundation.dart';

import '../repositories/hub_repository.dart';

class HubManagementProvider extends ChangeNotifier {
  final BaseHubRepository _repository;

  HubManagementProvider({BaseHubRepository? repository})
    : _repository = repository ?? FirestoreHubRepository();

  HubDashboardSummary _summary = HubDashboardSummary.initial();
  bool _isLoading = false;
  String? _errorMessage;

  HubDashboardSummary get summary => _summary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  double get occupancyRate {
    if (_summary.totalSpacesCount <= 0) return 0.0;
    final ratio = _summary.activeCheckedInCount / _summary.totalSpacesCount;
    return ratio.clamp(0.0, 1.0);
  }

  Stream<List<ShiftHandoverNote>> get shiftNotesStream =>
      _repository.watchShiftNotes();

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _summary = await _repository.fetchDashboardSummary();
    } catch (e) {
      _errorMessage = 'Failed to load dashboard metrics: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> toggleHubStatus({
    required bool isOpen,
    required String statusNote,
    required String updatedByUid,
    required String updatedByName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cleanNote = statusNote.trim().isEmpty
          ? (isOpen
                ? 'Open for student study and printing services.'
                : 'Hub temporarily closed by Secretariat.')
          : statusNote.trim();

      await _repository.updateHubOperationalStatus(
        isOpen: isOpen,
        statusNote: cleanNote,
        updatedByUid: updatedByUid,
        updatedByName: updatedByName,
      );

      _summary = HubDashboardSummary(
        isOpen: isOpen,
        statusNote: cleanNote,
        activeCheckedInCount: _summary.activeCheckedInCount,
        totalSpacesCount: _summary.totalSpacesCount,
        pendingBookingsCount: _summary.pendingBookingsCount,
        pendingPrintsCount: _summary.pendingPrintsCount,
        updatedByName: updatedByName,
        lastUpdated: DateTime.now(),
      );
      return true;
    } catch (e) {
      _errorMessage = 'Unable to update Hub status: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> postShiftNote({
    required String authorUid,
    required String authorName,
    required String message,
  }) async {
    if (message.trim().isEmpty) {
      _errorMessage = 'Shift note cannot be empty.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.addShiftNote(
        authorUid: authorUid,
        authorName: authorName,
        message: message,
      );
      return true;
    } catch (e) {
      _errorMessage = 'Failed to post shift note: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
=======

>>>>>>> origin/develop
