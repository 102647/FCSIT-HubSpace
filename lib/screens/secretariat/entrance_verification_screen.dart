import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/entrance_record.dart';
import '../../providers/entrance_provider.dart';

class EntranceVerificationScreen extends StatefulWidget {
  final String secretariatUid;
  final String secretariatName;

  const EntranceVerificationScreen({
    super.key,
    this.secretariatUid = 'secretariat_demo',
    this.secretariatName = 'Secretariat On-Duty',
  });

  @override
  State<EntranceVerificationScreen> createState() =>
      _EntranceVerificationScreenState();
}

class _EntranceVerificationScreenState
    extends State<EntranceVerificationScreen> {
  final _searchController = TextEditingController();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handleSearch() async {
    FocusScope.of(context).unfocus();
    await context.read<EntranceProvider>().lookupStudentOrBooking(
      _searchController.text,
    );
  }

  Future<void> _handleDecision(bool grantAccess) async {
    final provider = context.read<EntranceProvider>();
    final success = await provider.submitDecision(
      grantAccess: grantAccess,
      verifiedByUid: widget.secretariatUid,
      verifiedByName: widget.secretariatName,
      customReason: _reasonController.text,
    );

    if (!mounted) return;
    if (success) {
      _reasonController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            grantAccess
                ? 'Entry GRANTED and logged.'
                : 'Entry DENIED and logged.',
          ),
          backgroundColor: grantAccess
              ? Colors.green.shade700
              : Colors.red.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EntranceProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Entrance Verification (FR-02)'),
        actions: [
          if (provider.hasSearched)
            IconButton(
              tooltip: 'Clear search',
              onPressed: () {
                _searchController.clear();
                _reasonController.clear();
                provider.clearSearch();
              },
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Lookup Card
          Card(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Verify Student Access',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Enter a UNIMAS Matric Number (e.g., 102647) or Booking ID to check active Hub entry eligibility.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('verification_search_field'),
                    controller: _searchController,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _handleSearch(),
                    decoration: InputDecoration(
                      labelText: 'Matric Number or Booking ID',
                      hintText: 'e.g. 102647',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => _searchController.clear(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      key: const Key('verify_lookup_button'),
                      onPressed: provider.isLoading ? null : _handleSearch,
                      icon: provider.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search),
                      label: const Text('Check Booking Eligibility'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (provider.errorMessage != null) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: theme.colorScheme.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        provider.errorMessage!,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // 2. Verification Result & Secretariat Action Card
          if (provider.hasSearched) ...[
            const SizedBox(height: 16),
            _buildVerificationResultCard(context, provider),
          ],

          // 3. Recent Entry Logs
          const SizedBox(height: 24),
          Text(
            'Recent Entrance Logs',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<EntranceRecord>>(
            stream: provider.recentEntryChecksStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              final records = snapshot.data ?? [];
              if (records.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'No entrance verification records logged today.',
                    ),
                  ),
                );
              }

              return Column(
                children: records.map((rec) => _buildLogTile(rec)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationResultCard(
    BuildContext context,
    EntranceProvider provider,
  ) {
    final booking = provider.matchedBooking;
    final validationIssue = provider.validateBookingForEntry(booking);
    final isEligible = validationIssue == null;
    final timeFmt = DateFormat('dd MMM yyyy, hh:mm a');

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isEligible ? Colors.green.shade600 : Colors.orange.shade700,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isEligible
                      ? Icons.verified_user
                      : Icons.warning_amber_rounded,
                  color: isEligible
                      ? Colors.green.shade700
                      : Colors.orange.shade800,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isEligible ? 'Eligible for Entry' : 'Verification Alert',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isEligible
                          ? Colors.green.shade800
                          : Colors.orange.shade900,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            if (booking != null) ...[
              _infoRow(
                'Student',
                '${booking.studentName} (${booking.matricNumber})',
              ),
              _infoRow('Space', booking.spaceName),
              _infoRow('Booking ID', booking.bookingId),
              _infoRow('Status', booking.status.toUpperCase()),
              _infoRow(
                'Slot',
                '${timeFmt.format(booking.startTime)} – ${DateFormat('hh:mm a').format(booking.endTime)}',
              ),
            ] else ...[
              _infoRow('Searched Query', provider.lastQuery.toUpperCase()),
              const Text('No active booking record found in database.'),
            ],
            if (!isEligible) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  validationIssue,
                  style: TextStyle(
                    color: Colors.orange.shade900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              key: const Key('verification_note_field'),
              controller: _reasonController,
              decoration: const InputDecoration(
                labelText: 'Secretariat Note / Override Reason (Optional)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      key: const Key('deny_entry_button'),
                      onPressed: provider.isLoading
                          ? null
                          : () => _handleDecision(false),
                      icon: const Icon(Icons.block, color: Colors.red),
                      label: const Text(
                        'Deny Entry',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      key: const Key('grant_entry_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                      ),
                      onPressed: provider.isLoading
                          ? null
                          : () => _handleDecision(true),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Grant Entry'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildLogTile(EntranceRecord record) {
    final timeStr = DateFormat('hh:mm a, dd MMM').format(record.checkedAt);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: record.isGranted
              ? Colors.green.shade100
              : Colors.red.shade100,
          child: Icon(
            record.isGranted ? Icons.check : Icons.close,
            color: record.isGranted
                ? Colors.green.shade800
                : Colors.red.shade800,
          ),
        ),
        title: Text('${record.matricNumber} • ${record.studentName}'),
        subtitle: Text(
          '${record.spaceName ?? "No Space"} • ${record.reason}\n$timeStr by ${record.verifiedByName}',
        ),
        isThreeLine: true,
        trailing: Chip(
          label: Text(
            record.isGranted ? 'GRANTED' : 'DENIED',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
          backgroundColor: record.isGranted
              ? Colors.green.shade50
              : Colors.red.shade50,
        ),
      ),
    );
  }
}
