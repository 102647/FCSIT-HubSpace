import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/app_colors.dart';
import '../../providers/booking_provider.dart';

class BookSpaceScreen extends StatefulWidget {
  const BookSpaceScreen({super.key});

  @override
  State<BookSpaceScreen> createState() => _BookSpaceScreenState();
}

class _BookSpaceScreenState extends State<BookSpaceScreen> {
  String? selectedTable;
  DateTime? selectedDate;
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  bool isCheckingAvailability = false;

  bool? isTableAvailable;

  String? availabilityMessage;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> spacesStream =
      FirebaseFirestore.instance.collection('spaces').snapshots();

  void resetAvailability() {
    isTableAvailable = null;
    availabilityMessage = null;
  }

  String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  DateTime combineDateAndTime(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  // SELECT DATE
  Future<void> selectDate() async {
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 30)),
    );

    if (!mounted) return;

    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
        startTime = null;
        endTime = null;
        resetAvailability();
      });
    }
  }

  Future<TimeOfDay?> pickBookingTime(
    String title,
    List<TimeOfDay> options,
  ) async {
    if (options.isEmpty) {
      showMessage('No valid time slots available.');
      return null;
    }

    return showDialog<TimeOfDay>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(title),
        children: options.map((time) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, time),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(time.format(dialogContext)),
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> selectStartTime() async {
    if (selectedDate == null) {
      showMessage('Please select a booking date first.');
      return;
    }

    final now = DateTime.now();
    final options =
        List.generate(
          47,
          (index) => TimeOfDay(hour: index ~/ 2, minute: (index % 2) * 30),
        ).where((time) {
          return combineDateAndTime(selectedDate!, time).isAfter(now);
        }).toList();

    final pickedTime = await pickBookingTime('Select Start Time', options);

    if (!mounted || pickedTime == null) return;

    setState(() {
      startTime = pickedTime;
      endTime = null;
      resetAvailability();
    });
  }

  Future<void> selectEndTime() async {
    if (startTime == null || selectedDate == null) {
      showMessage('Please select a date and start time first.');
      return;
    }

    final startMinutes = startTime!.hour * 60 + startTime!.minute;

    final options = List.generate(4, (index) => startMinutes + (index + 1) * 30)
        .where((minutes) => minutes < 1440)
        .map((minutes) {
          return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
        })
        .toList();

    final pickedTime = await pickBookingTime('Select End Time', options);

    if (!mounted || pickedTime == null) return;

    setState(() {
      endTime = pickedTime;
      resetAvailability();
    });
  }

  Future<void> checkTableAvailability() async {
    if (selectedTable == null ||
        selectedDate == null ||
        startTime == null ||
        endTime == null) {
      showMessage('Please select a table, date and time first.');

      return;
    }

    final bookingStart = combineDateAndTime(selectedDate!, startTime!);

    final bookingEnd = combineDateAndTime(selectedDate!, endTime!);

    if (!bookingEnd.isAfter(bookingStart)) {
      showMessage('End time must be later than start time.');
      return;
    }

    if (!bookingStart.isAfter(DateTime.now())) {
      showMessage('Please select a future booking time.');
      return;
    }

    if (isCheckingAvailability) return;

    setState(() {
      isCheckingAvailability = true;
      isTableAvailable = null;
      availabilityMessage = null;
    });

    final provider = context.read<BookingProvider>();

    final selectedSpace = selectedTable!;

    final available = await provider.checkAvailability(
      spaceId: selectedSpace,
      startTime: bookingStart,
      endTime: bookingEnd,
    );

    if (!mounted) return;

    setState(() {
      isCheckingAvailability = false;

      final stillSame =
          selectedTable == selectedSpace &&
          selectedDate != null &&
          combineDateAndTime(selectedDate!, startTime!) == bookingStart &&
          combineDateAndTime(selectedDate!, endTime!) == bookingEnd;
      if (!stillSame) return; // selection changed, so ignore this result

      isTableAvailable = available;
      availabilityMessage = available
          ? 'Table $selectedSpace is available for your selected time.'
          : provider.errorMessage ?? 'Table $selectedSpace is unavailable.';
    });
  }

  // CREATE BOOKING
  Future<void> confirmBooking() async {
    final provider = context.read<BookingProvider>();

    if (provider.isLoading) return;

    if (selectedTable == null ||
        selectedDate == null ||
        startTime == null ||
        endTime == null) {
      showMessage('Please complete all booking details.');
      return;
    }

    final bookingStart = combineDateAndTime(selectedDate!, startTime!);

    final bookingEnd = combineDateAndTime(selectedDate!, endTime!);

    if (!bookingEnd.isAfter(bookingStart)) {
      showMessage('End time must be later than start time.');
      return;
    }

    if (!bookingStart.isAfter(DateTime.now())) {
      showMessage('Please select a future booking time.');
      return;
    }

    try {
      final selectedSpace = await FirebaseFirestore.instance
          .collection('spaces')
          .doc(selectedTable!)
          .get();

      if (!mounted) return;

      if (!selectedSpace.exists ||
          selectedSpace.data()?['type'] != 'Table' ||
          selectedSpace.data()?['status'] == 'Maintenance') {
        showMessage('This table is no longer available for booking.');
        return;
      }
    } catch (e) {
      if (!mounted) return;

      showMessage('Unable to verify the selected table.');
      return;
    }

    final availabilityProvider = context.read<BookingProvider>();

    final available = await availabilityProvider.checkAvailability(
      spaceId: selectedTable!,
      startTime: bookingStart,
      endTime: bookingEnd,
    );

    if (!mounted) return;

    if (!available) {
      showMessage(
        availabilityProvider.errorMessage ??
            'This table is no longer available.',
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage('Please log in before booking a table.');
      return;
    }

    // Confirm booking details before saving.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Booking'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Table: $selectedTable'),
              const SizedBox(height: 10),
              Text('Date: ${formatDate(selectedDate!)}'),
              const SizedBox(height: 10),
              Text('Start: ${startTime!.format(dialogContext)}'),
              const SizedBox(height: 10),
              Text('End: ${endTime!.format(dialogContext)}'),
            ],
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
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    final success = await provider.createBooking(
      studentId: user.uid,
      spaceId: selectedTable!,
      startTime: bookingStart,
      endTime: bookingEnd,
    );

    if (!mounted) return;

    if (success) {
      showMessage(
        provider.successMessage ??
            'Table booking submitted for Secretariat approval!',
        isError: false,
      );

      setState(() {
        selectedTable = null;
        selectedDate = null;
        startTime = null;
        endTime = null;
        resetAvailability();
      });
    } else {
      showMessage(provider.errorMessage ?? 'Booking failed.');
    }
  }

  // REUSABLE SELECTION FIELD
  Widget buildSelectionField({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    required bool enabled,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 10),

        InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade400),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary),

                const SizedBox(width: 15),

                Expanded(
                  child: Text(value, style: const TextStyle(fontSize: 15)),
                ),

                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookingProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text(
          'Book a Table',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Table Reservation',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              const Text(
                'Select your preferred table, date and time.',
                style: TextStyle(fontSize: 15),
              ),

              const SizedBox(height: 30),

              // TABLE SELECTION
              const Text(
                'Select Table',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: spacesStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text(
                      'Unable to load tables from Firebase.',
                      style: TextStyle(color: Colors.red),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // Retrieve table records
                  final tableDocs = snapshot.data!.docs.where((doc) {
                    final data = doc.data();

                    return data['type'] == 'Table';
                  }).toList();

                  // Sort tables by ID
                  tableDocs.sort((a, b) => a.id.compareTo(b.id));

                  if (tableDocs.isEmpty) {
                    return const Text('No tables are available in the system.');
                  }

                  // Check whether the previously selected table still exists.
                  final validSelection = tableDocs.any(
                    (doc) =>
                        doc.id == selectedTable &&
                        doc.data()['status'] != 'Maintenance',
                  );

                  final currentValue = validSelection ? selectedTable : null;

                  return DropdownButtonFormField<String>(
                    key: ValueKey(currentValue),
                    initialValue: currentValue,
                    isExpanded: true,

                    decoration: InputDecoration(
                      labelText: 'Choose a Table',
                      filled: true,
                      fillColor: AppColors.surface,
                      prefixIcon: const Icon(Icons.table_restaurant),

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),

                    items: tableDocs.map((doc) {
                      final data = doc.data();

                      final tableId = doc.id;
                      final tableName = data['name'] as String? ?? tableId;
                      final status = data['status'] as String? ?? 'Unknown';

                      final underMaintenance = status == 'Maintenance';

                      return DropdownMenuItem<String>(
                        value: tableId,
                        enabled: !underMaintenance,

                        child: Text(
                          '$tableName ($status)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),

                    onChanged: provider.isLoading
                        ? null
                        : (value) {
                            setState(() {
                              selectedTable = value;
                              resetAvailability();
                            });
                          },
                  );
                },
              ),

              const SizedBox(height: 25),

              buildSelectionField(
                title: 'Booking Date',
                value: selectedDate == null
                    ? 'Select Date'
                    : formatDate(selectedDate!),
                icon: Icons.calendar_today,
                onTap: selectDate,
                enabled: !provider.isLoading,
              ),

              const SizedBox(height: 25),

              buildSelectionField(
                title: 'Start Time',
                value: startTime == null
                    ? 'Select Start Time'
                    : startTime!.format(context),
                icon: Icons.access_time,
                onTap: selectStartTime,
                enabled: !provider.isLoading,
              ),

              const SizedBox(height: 25),

              buildSelectionField(
                title: 'End Time',
                value: endTime == null
                    ? 'Select End Time'
                    : endTime!.format(context),
                icon: Icons.access_time,
                onTap: selectEndTime,
                enabled: !provider.isLoading,
              ),

              SizedBox(
                width: double.infinity,
                height: 50,

                child: OutlinedButton.icon(
                  onPressed: provider.isLoading || isCheckingAvailability
                      ? null
                      : checkTableAvailability,

                  icon: isCheckingAvailability
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),

                  label: Text(
                    isCheckingAvailability
                        ? 'Checking Availability...'
                        : 'Check Availability',
                  ),

                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,

                    side: const BorderSide(color: AppColors.primary),

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              // AVAILABILITY RESULT
              if (availabilityMessage != null)
                Container(
                  width: double.infinity,

                  padding: const EdgeInsets.all(15),

                  decoration: BoxDecoration(
                    color: isTableAvailable == true
                        ? Colors.green.shade50
                        : Colors.red.shade50,

                    borderRadius: BorderRadius.circular(10),

                    border: Border.all(
                      color: isTableAvailable == true
                          ? Colors.green
                          : Colors.red,
                    ),
                  ),

                  child: Row(
                    children: [
                      Icon(
                        isTableAvailable == true
                            ? Icons.check_circle
                            : Icons.cancel,

                        color: isTableAvailable == true
                            ? Colors.green
                            : Colors.red,
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Text(
                          availabilityMessage!,

                          style: TextStyle(
                            color: isTableAvailable == true
                                ? Colors.green.shade800
                                : Colors.red.shade800,

                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColors.primary),

                    SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'Table bookings remain pending until reviewed '
                        'by the Secretariat.',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: provider.isLoading ? null : confirmBooking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: provider.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Confirm Booking',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
