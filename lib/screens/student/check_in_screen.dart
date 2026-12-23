import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/booking_lifecycle_provider.dart';
import '../../repositories/booking_lifecycle_repository.dart';
import '../../widgets/check_in_actions.dart';

/// FR-05: lists the student's bookings with Check in / Check out buttons.
/// Opening it also releases any booking that was not checked in on time.
class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  String? _uid;
  Stream<List<BookingSummary>>? _stream;

  @override
  void initState() {
    super.initState();
    _uid = context.read<AuthProvider>().user?.uid;
    if (_uid != null) {
      _stream = context.read<BookingLifecycleProvider>().watchMine(_uid!);
      WidgetsBinding.instance.addPostFrameCallback((_) => _release());
    }
  }

  Future<void> _release() async {
    final count = await context
        .read<BookingLifecycleProvider>()
        .releaseUnclaimed(userId: _uid);
    if (!mounted || count == 0) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$count booking(s) released because they were not '
          'checked in on time.',
        ),
      ),
    );
  }

  String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My check-ins'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => Navigator.pushNamed(context, '/notifications'),
          ),
        ],
      ),
      body: _stream == null
          ? const Center(child: Text('Please log in to see your bookings.'))
          : StreamBuilder<List<BookingSummary>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Could not load your bookings.'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final bookings = snapshot.data!;
                if (bookings.isEmpty) {
                  return const Center(child: Text('You have no bookings yet.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: bookings.length,
                  itemBuilder: (context, i) {
                    final b = bookings[i];
                    return Card(
                      child: ListTile(
                        title: Text(b.spaceLabel),
                        subtitle: Text(
                          '${_fmt(b.startTime)} - ${_fmt(b.endTime)}',
                        ),
                        trailing: CheckInActions(
                          bookingId: b.id,
                          status: b.status,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
