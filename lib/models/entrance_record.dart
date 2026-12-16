import 'package:cloud_firestore/cloud_firestore.dart';

enum EntranceVerificationStatus { granted, denied }

/// Represents an entrance verification check logged by a Secretariat member
/// in the `entryChecks` Firestore collection (FR-02).
class EntranceRecord {
  final String id;
  final String matricNumber;
  final String studentName;
  final String? bookingId;
  final String? spaceId;
  final String? spaceName;
  final EntranceVerificationStatus status;
  final String reason;
  final String verifiedByUid;
  final String verifiedByName;
  final DateTime checkedAt;

  const EntranceRecord({
    required this.id,
    required this.matricNumber,
    required this.studentName,
    this.bookingId,
    this.spaceId,
    this.spaceName,
    required this.status,
    required this.reason,
    required this.verifiedByUid,
    required this.verifiedByName,
    required this.checkedAt,
  });

  bool get isGranted => status == EntranceVerificationStatus.granted;

  factory EntranceRecord.fromMap(String id, Map<String, dynamic> map) {
    final rawTimestamp = map['checkedAt'];
    DateTime parsedDate;
    if (rawTimestamp is Timestamp) {
      parsedDate = rawTimestamp.toDate();
    } else if (rawTimestamp is String) {
      parsedDate = DateTime.tryParse(rawTimestamp) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return EntranceRecord(
      id: id,
      matricNumber: (map['matricNumber'] ?? '') as String,
      studentName: (map['studentName'] ?? 'Unknown Student') as String,
      bookingId: map['bookingId'] as String?,
      spaceId: map['spaceId'] as String?,
      spaceName: map['spaceName'] as String?,
      status: (map['status'] == 'granted')
          ? EntranceVerificationStatus.granted
          : EntranceVerificationStatus.denied,
      reason: (map['reason'] ?? '') as String,
      verifiedByUid: (map['verifiedByUid'] ?? '') as String,
      verifiedByName: (map['verifiedByName'] ?? 'Secretariat') as String,
      checkedAt: parsedDate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'matricNumber': matricNumber.trim().toUpperCase(),
      'studentName': studentName,
      'bookingId': bookingId,
      'spaceId': spaceId,
      'spaceName': spaceName,
      'status': status.name,
      'reason': reason,
      'verifiedByUid': verifiedByUid,
      'verifiedByName': verifiedByName,
      'checkedAt': Timestamp.fromDate(checkedAt),
    };
  }
}

/// Lightweight DTO representing an active/approved booking found during lookup.
class VerifiableBooking {
  final String bookingId;
  final String matricNumber;
  final String studentName;
  final String spaceId;
  final String spaceName;
  final String status; // e.g. 'approved', 'checked_in', 'pending', 'cancelled'
  final DateTime startTime;
  final DateTime endTime;

  const VerifiableBooking({
    required this.bookingId,
    required this.matricNumber,
    required this.studentName,
    required this.spaceId,
    required this.spaceName,
    required this.status,
    required this.startTime,
    required this.endTime,
  });

  factory VerifiableBooking.fromMap(String id, Map<String, dynamic> map) {
    DateTime parseTime(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return VerifiableBooking(
      bookingId: id,
      matricNumber: (map['matricNumber'] ?? '') as String,
      studentName: (map['studentName'] ?? 'Student') as String,
      spaceId: (map['spaceId'] ?? '') as String,
      spaceName: (map['spaceName'] ?? 'Hub Space') as String,
      status: (map['status'] ?? 'pending') as String,
      startTime: parseTime(map['startTime']),
      endTime: parseTime(map['endTime']),
    );
  }
}
