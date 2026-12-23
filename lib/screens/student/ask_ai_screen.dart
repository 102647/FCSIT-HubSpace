import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/ai_models.dart';
import '../../providers/ai_provider.dart';
import '../../providers/booking_provider.dart';

class AskAiScreen extends StatefulWidget {
  const AskAiScreen({super.key});

  @override
  State<AskAiScreen> createState() => _AskAiScreenState();
}

class _AskAiScreenState extends State<AskAiScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final ai = context.read<AiProvider>();
    if (ai.isThinking || _controller.text.trim().isEmpty) return;
    ai.ask(_controller.text);
    _controller.clear();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _book(TableMatch match) async {
    final bookings = context.read<BookingProvider>();
    final ai = context.read<AiProvider>();
    if (bookings.isLoading) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return _snack('Please log in before booking a table.');

    final local = MaterialLocalizations.of(context);
    String time(DateTime t) => local.formatTimeOfDay(TimeOfDay.fromDateTime(t));

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Book ${match.name}?'),
        content: Text(
          '${local.formatMediumDate(match.start)}\n${time(match.start)} - ${time(match.end)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await bookings.createBooking(
      studentId: user.uid,
      spaceId: match.id,
      startTime: match.start,
      endTime: match.end,
    );
    if (success) ai.markBooked(match);
    if (!mounted) return;
    _snack(
      success
          ? 'Table booking submitted for Secretariat approval!'
          : bookings.errorMessage ?? 'Booking failed.',
    );
  }

  Widget _bubble(ChatMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 290),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: message.isUser ? AppColors.accent : const Color(0xFF6E7277),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(message.text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _matchCard(TableMatch match, bool busy) {
    return Card(
      color: AppColors.field,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(
          match.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Free from ${TimeOfDay.fromDateTime(match.start).format(context)} · ${match.capacity} seats',
        ),
        trailing: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
          onPressed: match.booked || busy ? null : () => _book(match),
          child: Text(match.booked ? 'Booked' : 'Book'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ai = context.watch<AiProvider>();
    final busy = context.watch<BookingProvider>().isLoading;
    // Newest first, because the list is reversed to stay at the bottom.
    final messages = ai.messages.reversed.toList();

    return Scaffold(
      backgroundColor: const Color(0xFF9DB2DB),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ask AI', style: TextStyle(fontWeight: FontWeight.bold)),
            Text(
              'Availability questions in plain language',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: messages.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Try: "Is there a table for 6 people at 2 PM tomorrow?"',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: messages.length,
                      itemBuilder: (_, i) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _bubble(messages[i]),
                          for (final m in messages[i].matches)
                            _matchCard(m, busy),
                        ],
                      ),
                    ),
            ),
            if (ai.isThinking) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Type here..',
                        filled: true,
                        fillColor: AppColors.field,
                        border: OutlineInputBorder(borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    onPressed: ai.isThinking ? null : _send,
                    icon: const Icon(Icons.send_outlined),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
