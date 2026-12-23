import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/booking.dart';
import '../../providers/booking_provider.dart';

class BookingApprovalsScreen extends StatefulWidget {
  const BookingApprovalsScreen({super.key});

  @override
  State<BookingApprovalsScreen> createState() =>
      _BookingApprovalsScreenState();
}

class _BookingApprovalsScreenState
    extends State<BookingApprovalsScreen> {

  bool isVerifying = true;
  bool isAuthorized = false;

  String? verificationError;

  late final Stream<QuerySnapshot<Map<String, dynamic>>>
      pendingBookingsStream = FirebaseFirestore.instance
          .collection('bookings')
          .where(
            'status',
            isEqualTo: BookingStatus.pending.name,
          )
          .snapshots();

  @override
  void initState() {
    super.initState();
    verifySecretariat();
  }

  // VERIFY SECRETARIAT ACCOUNT
  Future<void> verifySecretariat() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          isAuthorized = false;
          isVerifying = false;
          verificationError = 'Please log in first.';
        });

        return;
      }

      final token = await user.getIdTokenResult(true);

      if (!mounted) return;

      setState(() {
        // Assumes a trusted administrator has assigned
        // this Firebase custom claim.
        isAuthorized =
            token.claims?['secretariat'] == true;

        isVerifying = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isVerifying = false;
        verificationError = 'Unable to verify your account.';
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
    final hour =
        date.hour % 12 == 0 ? 12 : date.hour % 12;

    final minute = date.minute.toString().padLeft(2, '0');

    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  Future<void> reviewBooking(
    Booking booking,
    String action,
  ) async {

    final provider = context.read<BookingProvider>();

    // Prevent duplicate requests
    if (provider.isLoading) {
      return;
    }

    final isApproval = action == 'approve';

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            isApproval
                ? 'Approve Booking'
                : 'Reject Booking',
          ),

          content: Text(
            isApproval
                ? 'Are you sure you want to approve '
                'the booking for ${booking.spaceId}?'
                : 'Are you sure you want to reject '
                'the booking for ${booking.spaceId}?',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },

              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isApproval ? Colors.green : Colors.red,

                foregroundColor: Colors.white,
              ),

              child: Text(
                isApproval ? 'Approve' : 'Reject',
              ),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) {
      return;
    }

    // Submit the request through BookingProvider
    final success = await provider.reviewBooking(
      bookingId: booking.id,
      action: action,
    );

    if (!mounted) return;

    // Display result
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? provider.successMessage ??
                  'Booking reviewed successfully.'
              : provider.errorMessage ??
                  'Unable to review booking.',
        ),

        backgroundColor:
            success ? Colors.green : Colors.red,
      ),
    );
  }

  // BUILD BOOKING CARD
  Widget buildBookingCard(Booking booking) {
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
            // SPACE NAME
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
                    horizontal: 12,
                    vertical: 6,
                  ),

                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),

                  child: const Text(
                    'Pending',

                    style: TextStyle(
                      color: Colors.deepOrange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const Divider(height: 25),

            // STUDENT ID
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: 20,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    'Student ID: ${booking.studentId}',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // BOOKING DATE
            Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 20,
                ),

                const SizedBox(width: 10),

                Text(
                  formatDate(booking.startTime),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // BOOKING TIME
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 20,
                ),

                const SizedBox(width: 10),

                Text(
                  '${formatTime(booking.startTime)} - '
                  '${formatTime(booking.endTime)}',
                ),
              ],
            ),

            const SizedBox(height: 15),

            // BOOKING ID
            Text(
              'Booking ID: ${booking.id}',

              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 20),

            // APPROVAL CONTROLS
            Consumer<BookingProvider>(
              builder: (context, provider, child) {

                return Row(
                  children: [

                    // APPROVE BUTTON
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: provider.isLoading
                            ? null
                            : () => reviewBooking(
                                  booking,
                                  'approve',
                                ),

                        icon: const Icon(
                          Icons.check_circle,
                          size: 18,
                        ),

                        label: const Text('Approve'),

                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    // REJECT BUTTON
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: provider.isLoading
                            ? null
                            : () => reviewBooking(
                                  booking,
                                  'reject',
                                ),

                        icon: const Icon(
                          Icons.cancel,
                          size: 18,
                        ),

                        label: const Text('Reject'),

                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,

                          side: const BorderSide(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),

                  ],
                );
              },
            ),

            const SizedBox(height: 8),

            const Text(
              'Approval actions will be enabled '
              'after secure backend integration.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // BUILD PENDING BOOKING LIST
  Widget buildPendingBookings() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: pendingBookingsStream,

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Unable to retrieve booking requests.',
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final bookings = <Booking>[];

        for (final document in snapshot.data!.docs) {
          try {
            bookings.add(
              Booking.fromMap(
                document.id,
                document.data(),
              ),
            );
          } catch (e) {
            debugPrint(
              'Invalid booking ${document.id}: $e',
            );
          }
        }

        bookings.sort(
          (a, b) =>
              a.startTime.compareTo(b.startTime),
        );

        if (bookings.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,

              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 65,
                  color: Colors.green,
                ),

                SizedBox(height: 15),

                Text(
                  'No Pending Bookings',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                SizedBox(height: 8),

                Text(
                  'There are no booking requests '
                  'waiting for approval.',
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),

          itemCount: bookings.length,

          itemBuilder: (context, index) {
            return buildBookingCard(
              bookings[index],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,

        title: const Text(
          'Booking Approvals',

          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: isVerifying
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : !isAuthorized
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),

                    child: Column(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        const Icon(
                          Icons.lock_outline,
                          size: 60,
                          color: Colors.red,
                        ),

                        const SizedBox(height: 15),

                        const Text(
                          'Access Restricted',

                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          verificationError ??
                              'Only authorized secretariat '
                                  'members can access this page.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : buildPendingBookings(),
    );
  }
}
