import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/booking.dart';
import '../../providers/booking_provider.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() =>
      _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  String? studentId;

  @override
  void initState() {
    super.initState();

    studentId = FirebaseAuth.instance.currentUser?.uid;

    if (studentId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        context
            .read<BookingProvider>()
            .loadStudentBookings(studentId!);
      });
    }
  }

  // FORMAT DATE
  String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  // FORMAT TIME
  String formatTime(DateTime date) {
    final hour = date.hour % 12 == 0
        ? 12
        : date.hour % 12;

    final minute = date.minute.toString().padLeft(2, '0');

    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  // STATUS COLOR
  Color statusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.confirmed:
        return Colors.green;

      case BookingStatus.pending:
        return Colors.orange;

      case BookingStatus.cancelled:
        return Colors.red;

      case BookingStatus.rejected:
        return Colors.red;

      case BookingStatus.completed:
        return Colors.blueGrey;
    }
  }

  // STATUS TEXT
  String statusText(BookingStatus status) {
    switch (status) {
      case BookingStatus.confirmed:
        return 'Confirmed';

      case BookingStatus.pending:
        return 'Pending';

      case BookingStatus.cancelled:
        return 'Cancelled';

      case BookingStatus.rejected:
        return 'Rejected';

      case BookingStatus.completed:
        return 'Completed';
    }
  }

  // CANCEL BOOKING
  Future<void> cancelBooking(Booking booking) async {
    if (studentId == null) return;

    final provider = context.read<BookingProvider>();

    if (provider.isLoading) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancel Booking'),
          content: Text(
            'Are you sure you want to cancel '
            '${booking.spaceId}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('No'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Yes, Cancel'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    final success = await provider.cancelBooking(
      bookingId: booking.id,
      studentId: studentId!,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Booking cancelled successfully!'
              : provider.errorMessage ??
                  'Unable to cancel booking.',
        ),
        backgroundColor:
            success ? Colors.green : Colors.red,
      ),
    );
  }

  // BOOKING CARD
  Widget buildBookingCard(
    Booking booking, {
    required bool isUpcoming,
    required bool isLoading,
  }) {
    final canCancel = isUpcoming &&
        booking.startTime.isAfter(DateTime.now()) &&
        (booking.status == BookingStatus.confirmed ||
            booking.status == BookingStatus.pending);

    return Card(
      color: AppColors.surface,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),

      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // TABLE AND STATUS
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.spaceId,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor(booking.status)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Text(
                    statusText(booking.status),
                    style: TextStyle(
                      color: statusColor(booking.status),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const Divider(height: 25),

            // DATE
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 20),
                const SizedBox(width: 10),
                Text(formatDate(booking.startTime)),
              ],
            ),

            const SizedBox(height: 12),

            // TIME
            Row(
              children: [
                const Icon(Icons.access_time, size: 20),
                const SizedBox(width: 10),
                Text(
                  '${formatTime(booking.startTime)} - '
                  '${formatTime(booking.endTime)}',
                ),
              ],
            ),

            const SizedBox(height: 12),

            // BOOKING ID
            Text(
              'Booking ID: ${booking.id}',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),

            // CANCEL BUTTON
            if (canCancel) ...[
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () => cancelBooking(booking),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Cancel Booking'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(
                      color: Colors.red,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // BOOKING LIST
  Widget buildBookingList(
    List<Booking> bookings, {
    required bool isUpcoming,
    required bool isLoading,
  }) {
    if (bookings.isEmpty) {
      return const Center(
        child: Text(
          'No bookings found.',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        return buildBookingCard(
          bookings[index],
          isUpcoming: isUpcoming,
          isLoading: isLoading,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookingProvider>();

    final now = DateTime.now();

    // UPCOMING BOOKINGS
    final upcomingBookings = provider.bookings.where((booking) {
      return booking.endTime.isAfter(now) &&
          (booking.status == BookingStatus.confirmed ||
              booking.status == BookingStatus.pending);
    }).toList();

    // BOOKING HISTORY
    final historyBookings = provider.bookings.where((booking) {
      return !upcomingBookings.contains(booking);
    }).toList();

    upcomingBookings.sort(
      (a, b) => a.startTime.compareTo(b.startTime),
    );

    historyBookings.sort(
      (a, b) => b.startTime.compareTo(a.startTime),
    );

    return DefaultTabController(
      length: 2,

      child: Scaffold(
        backgroundColor: AppColors.background,

        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,

          title: const Text(
            'My Bookings',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,

            tabs: [
              Tab(text: 'Upcoming'),
              Tab(text: 'History'),
            ],
          ),
        ),

        body: studentId == null
            ? const Center(
                child: Text(
                  'Please log in to view your bookings.',
                ),
              )
            : provider.isLoading && provider.bookings.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : provider.errorMessage != null &&
                        provider.bookings.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            provider.errorMessage!,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : TabBarView(
                        children: [
                          buildBookingList(
                            upcomingBookings,
                            isUpcoming: true,
                            isLoading: provider.isLoading,
                          ),

                          buildBookingList(
                            historyBookings,
                            isUpcoming: false,
                            isLoading: provider.isLoading,
                          ),
                        ],
                      ),
      ),
    );
  }
}
