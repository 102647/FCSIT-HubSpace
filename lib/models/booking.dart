
import 'package:cloud_firestore/cloud_firestore.dart';

enum BookingStatus {
  pending,
  confirmed,
  cancelled,
  rejected,
  completed,
}

class Booking {
  final String id;
  final String studentId;
  final String spaceId;
  final DateTime startTime;
  final DateTime endTime;
  final BookingStatus status;
  final DateTime createdAt;

  Booking({
    required this.id,
    required this.studentId,
    required this.spaceId,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.createdAt,
  });

  // Convert booking information into Firestore data
  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'spaceId': spaceId,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  // Convert Firestore data into a Booking object
  factory Booking.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    return Booking(
      id: id,

      studentId: data['studentId'] as String,

      spaceId: data['spaceId'] as String,

      startTime:
          (data['startTime'] as Timestamp).toDate(),

      endTime:
          (data['endTime'] as Timestamp).toDate(),

      status: BookingStatus.values.byName(
        data['status'] as String,
      ),

      createdAt:
          (data['createdAt'] as Timestamp).toDate(),
    );
  }

  // Create a new Booking object with updated information
  Booking copyWith({
    String? id,
    String? studentId,
    String? spaceId,
    DateTime? startTime,
    DateTime? endTime,
    BookingStatus? status,
    DateTime? createdAt,
  }) {
    return Booking(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      spaceId: spaceId ?? this.spaceId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}