/// Lifecycle of a booking (SDS 3.3.4). Stored in Firestore as the enum name.
enum BookingStatus {
  pending,
  confirmed,
  checkedIn,
  checkedOut,
  released,
  cancelled;

  String get value => name;

  static BookingStatus fromString(String? value) {
    return BookingStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => BookingStatus.pending,
    );
  }
}
