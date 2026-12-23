/// Booking lifecycle statuses stored in Firestore.
enum BookingStatus {
  pending,
  confirmed,
  checkedIn,
  checkedOut,
  released,
  cancelled,
  rejected,
  completed;

  String get value => name;

  static BookingStatus fromString(String? value) {
    return BookingStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => BookingStatus.pending,
    );
  }
}
