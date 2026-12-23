import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/booking_status.dart';
import '../providers/booking_lifecycle_provider.dart';

/// Check in / Check out buttons for one booking. FR-04's booking screen can
/// reuse this widget: CheckInActions(bookingId: id, status: status).
class CheckInActions extends StatelessWidget {
  const CheckInActions({
    super.key,
    required this.bookingId,
    required this.status,
  });

  final String bookingId;
  final BookingStatus status;

  Future<void> _run(
    BuildContext context,
    Future<bool> Function(BookingLifecycleProvider) action,
    String successMessage,
  ) async {
    final provider = context.read<BookingLifecycleProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await action(provider);
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? successMessage : (provider.error ?? 'Failed.')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<BookingLifecycleProvider>().isBusy;

    switch (status) {
      case BookingStatus.confirmed:
        return FilledButton.icon(
          onPressed: busy
              ? null
              : () => _run(
                  context,
                  (p) => p.checkIn(bookingId),
                  'Checked in. Enjoy your space!',
                ),
          icon: const Icon(Icons.login),
          label: const Text('Check in'),
        );
      case BookingStatus.checkedIn:
        return OutlinedButton.icon(
          onPressed: busy
              ? null
              : () => _run(
                  context,
                  (p) => p.checkOut(bookingId),
                  'Checked out. Thank you!',
                ),
          icon: const Icon(Icons.logout),
          label: const Text('Check out'),
        );
      case BookingStatus.checkedOut:
        return const Chip(label: Text('Checked out'));
      case BookingStatus.released:
        return const Chip(label: Text('Released'));
      case BookingStatus.pending:
        return const Chip(label: Text('Waiting for approval'));
      case BookingStatus.cancelled:
        return const Chip(label: Text('Cancelled'));
      case BookingStatus.rejected:
        return const Chip(label: Text('Rejected'));
      case BookingStatus.completed:
        return const Chip(label: Text('Completed'));
    }
  }
}
