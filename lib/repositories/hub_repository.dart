<<<<<<< HEAD
import 'package:cloud_firestore/cloud_firestore.dart';

class HubDashboardSummary {
  final bool isOpen;
  final String statusNote;
  final int activeCheckedInCount;
  final int totalSpacesCount;
  final int pendingBookingsCount;
  final int pendingPrintsCount;
  final String updatedByName;
  final DateTime lastUpdated;

  const HubDashboardSummary({
    required this.isOpen,
    required this.statusNote,
    required this.activeCheckedInCount,
    required this.totalSpacesCount,
    required this.pendingBookingsCount,
    required this.pendingPrintsCount,
    required this.updatedByName,
    required this.lastUpdated,
  });

  factory HubDashboardSummary.initial() {
    return HubDashboardSummary(
      isOpen: true,
      statusNote: 'Open for student study and printing services.',
      activeCheckedInCount: 0,
      totalSpacesCount: 12,
      pendingBookingsCount: 0,
      pendingPrintsCount: 0,
      updatedByName: 'System',
      lastUpdated: DateTime.now(),
    );
  }
}

class ShiftHandoverNote {
  final String id;
  final String authorUid;
  final String authorName;
  final String message;
  final DateTime createdAt;

  const ShiftHandoverNote({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.message,
    required this.createdAt,
  });

  factory ShiftHandoverNote.fromMap(String id, Map<String, dynamic> map) {
    final rawTime = map['createdAt'];
    DateTime parsed;
    if (rawTime is Timestamp) {
      parsed = rawTime.toDate();
    } else if (rawTime is String) {
      parsed = DateTime.tryParse(rawTime) ?? DateTime.now();
    } else {
      parsed = DateTime.now();
    }

    return ShiftHandoverNote(
      id: id,
      authorUid: (map['authorUid'] ?? '') as String,
      authorName: (map['authorName'] ?? 'Secretariat') as String,
      message: (map['message'] ?? '') as String,
      createdAt: parsed,
    );
  }
}

abstract class BaseHubRepository {
  Future<HubDashboardSummary> fetchDashboardSummary();

  Future<void> updateHubOperationalStatus({
    required bool isOpen,
    required String statusNote,
    required String updatedByUid,
    required String updatedByName,
  });

  Future<ShiftHandoverNote> addShiftNote({
    required String authorUid,
    required String authorName,
    required String message,
  });

  Stream<List<ShiftHandoverNote>> watchShiftNotes({int limit = 10});
}

class FirestoreHubRepository implements BaseHubRepository {
  final FirebaseFirestore _firestore;

  FirestoreHubRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<HubDashboardSummary> fetchDashboardSummary() async {
    final statusDoc = await _firestore
        .collection('hubInfo')
        .doc('operationalStatus')
        .get();
    final statusData = statusDoc.data() ?? <String, dynamic>{};

    final checkedInSnap = await _firestore
        .collection('bookings')
        .where('status', isEqualTo: 'checked_in')
        .get();

    final pendingBookingsSnap = await _firestore
        .collection('bookings')
        .where('status', isEqualTo: 'pending')
        .get();

    final pendingPrintsSnap = await _firestore
        .collection('printRequests')
        .where('status', isEqualTo: 'pending')
        .get();

    final spacesSnap = await _firestore.collection('spaces').get();

    final rawTime = statusData['lastUpdated'];
    final lastUpdated = rawTime is Timestamp
        ? rawTime.toDate()
        : DateTime.now();

    return HubDashboardSummary(
      isOpen: (statusData['isOpen'] ?? true) as bool,
      statusNote:
          (statusData['statusNote'] ??
                  'Open for student study and printing services.')
              as String,
      activeCheckedInCount: checkedInSnap.docs.length,
      totalSpacesCount: spacesSnap.docs.isEmpty ? 12 : spacesSnap.docs.length,
      pendingBookingsCount: pendingBookingsSnap.docs.length,
      pendingPrintsCount: pendingPrintsSnap.docs.length,
      updatedByName: (statusData['updatedByName'] ?? 'Secretariat') as String,
      lastUpdated: lastUpdated,
    );
  }

  @override
  Future<void> updateHubOperationalStatus({
    required bool isOpen,
    required String statusNote,
    required String updatedByUid,
    required String updatedByName,
  }) async {
    await _firestore.collection('hubInfo').doc('operationalStatus').set({
      'isOpen': isOpen,
      'statusNote': statusNote.trim(),
      'updatedByUid': updatedByUid,
      'updatedByName': updatedByName,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<ShiftHandoverNote> addShiftNote({
    required String authorUid,
    required String authorName,
    required String message,
  }) async {
    final docRef = _firestore.collection('shiftNotes').doc();
    final now = DateTime.now();
    await docRef.set({
      'authorUid': authorUid,
      'authorName': authorName,
      'message': message.trim(),
      'createdAt': Timestamp.fromDate(now),
    });

    return ShiftHandoverNote(
      id: docRef.id,
      authorUid: authorUid,
      authorName: authorName,
      message: message.trim(),
      createdAt: now,
    );
  }

  @override
  Stream<List<ShiftHandoverNote>> watchShiftNotes({int limit = 10}) {
    return _firestore
        .collection('shiftNotes')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ShiftHandoverNote.fromMap(d.id, d.data()))
              .toList(),
        );
  }
}
=======

>>>>>>> origin/develop
