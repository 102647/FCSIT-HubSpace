import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fcsit_hubspace/providers/hub_management_provider.dart';
import 'package:fcsit_hubspace/repositories/hub_repository.dart';

class FakeHubRepository implements BaseHubRepository {
  HubDashboardSummary currentSummary = HubDashboardSummary(
    isOpen: true,
    statusNote: 'Open for study',
    activeCheckedInCount: 6,
    totalSpacesCount: 12,
    pendingBookingsCount: 3,
    pendingPrintsCount: 4,
    updatedByName: 'Secretariat Dhika',
    lastUpdated: DateTime(2026, 12, 16, 14, 0),
  );

  final List<ShiftHandoverNote> notes = [];
  final _notesController =
      StreamController<List<ShiftHandoverNote>>.broadcast();

  @override
  Future<HubDashboardSummary> fetchDashboardSummary() async => currentSummary;

  @override
  Future<void> updateHubOperationalStatus({
    required bool isOpen,
    required String statusNote,
    required String updatedByUid,
    required String updatedByName,
  }) async {
    currentSummary = HubDashboardSummary(
      isOpen: isOpen,
      statusNote: statusNote,
      activeCheckedInCount: currentSummary.activeCheckedInCount,
      totalSpacesCount: currentSummary.totalSpacesCount,
      pendingBookingsCount: currentSummary.pendingBookingsCount,
      pendingPrintsCount: currentSummary.pendingPrintsCount,
      updatedByName: updatedByName,
      lastUpdated: DateTime.now(),
    );
  }

  @override
  Future<ShiftHandoverNote> addShiftNote({
    required String authorUid,
    required String authorName,
    required String message,
  }) async {
    final note = ShiftHandoverNote(
      id: 'note_${notes.length + 1}',
      authorUid: authorUid,
      authorName: authorName,
      message: message.trim(),
      createdAt: DateTime.now(),
    );
    notes.insert(0, note);
    _notesController.add(List.unmodifiable(notes));
    return note;
  }

  @override
  Stream<List<ShiftHandoverNote>> watchShiftNotes({int limit = 10}) async* {
    yield List.unmodifiable(notes);
    yield* _notesController.stream;
  }
}

void main() {
  group('HubManagementProvider FR-06 Logic', () {
    late FakeHubRepository fakeRepo;
    late HubManagementProvider provider;

    setUp(() {
      fakeRepo = FakeHubRepository();
      provider = HubManagementProvider(repository: fakeRepo);
    });

    test('loads summary metrics and computes occupancy rate', () async {
      await provider.loadDashboard();

      expect(provider.summary.activeCheckedInCount, 6);
      expect(provider.summary.pendingBookingsCount, 3);
      expect(provider.summary.pendingPrintsCount, 4);
      expect(provider.occupancyRate, 0.5);
    });

    test('toggles Hub operational status and updates status note', () async {
      await provider.loadDashboard();
      final ok = await provider.toggleHubStatus(
        isOpen: false,
        statusNote: 'Closed for cleaning',
        updatedByUid: 'sec_102647',
        updatedByName: 'Secretariat Dhika',
      );

      expect(ok, isTrue);
      expect(provider.summary.isOpen, isFalse);
      expect(provider.summary.statusNote, 'Closed for cleaning');
    });

    test('posts non-empty shift handover notes', () async {
      final emptyOk = await provider.postShiftNote(
        authorUid: 'sec_102647',
        authorName: 'Secretariat Dhika',
        message: '   ',
      );
      expect(emptyOk, isFalse);

      final validOk = await provider.postShiftNote(
        authorUid: 'sec_102647',
        authorName: 'Secretariat Dhika',
        message: 'Printer 2 toner replaced.',
      );
      expect(validOk, isTrue);
      expect(fakeRepo.notes.length, 1);
    });
  });
}
