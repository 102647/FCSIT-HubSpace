import '../../providers/auth_provider.dart';
import 'booking_approvals_screen.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../providers/entrance_provider.dart';
import '../../providers/hub_management_provider.dart';
import '../../repositories/hub_repository.dart';
import 'entrance_verification_screen.dart';

class SecretariatDashboardScreen extends StatefulWidget {
  final String secretariatUid;
  final String secretariatName;
  final VoidCallback? onOpenBookingApprovals;
  final VoidCallback? onOpenPrintQueue;
  final VoidCallback? onOpenEntranceVerification;

  const SecretariatDashboardScreen({
    super.key,
    this.secretariatUid = 'secretariat_demo',
    this.secretariatName = 'Secretariat On-Duty',
    this.onOpenBookingApprovals,
    this.onOpenPrintQueue,
    this.onOpenEntranceVerification,
  });

  @override
  State<SecretariatDashboardScreen> createState() =>
      _SecretariatDashboardScreenState();
}

class _SecretariatDashboardScreenState
    extends State<SecretariatDashboardScreen> {
  final _statusNoteController = TextEditingController();
  final _shiftNoteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HubManagementProvider>().loadDashboard();
      }
    });
  }

  @override
  void dispose() {
    _statusNoteController.dispose();
    _shiftNoteController.dispose();
    super.dispose();
  }

  void _navigateToEntranceVerification() {
    if (widget.onOpenEntranceVerification != null) {
      widget.onOpenEntranceVerification!();
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) {
          // Reuse existing EntranceProvider if mounted above, otherwise create one
          EntranceProvider? existing;
          try {
            existing = context.read<EntranceProvider>();
          } catch (_) {
            existing = null;
          }

          if (existing != null) {
            return ChangeNotifierProvider.value(
              value: existing,
              child: EntranceVerificationScreen(
                secretariatUid: widget.secretariatUid,
                secretariatName: widget.secretariatName,
              ),
            );
          }

          return ChangeNotifierProvider(
            create: (_) => EntranceProvider(),
            child: EntranceVerificationScreen(
              secretariatUid: widget.secretariatUid,
              secretariatName: widget.secretariatName,
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleStatusToggle(bool newValue) async {
    final provider = context.read<HubManagementProvider>();
    final ok = await provider.toggleHubStatus(
      isOpen: newValue,
      statusNote: _statusNoteController.text,
      updatedByUid: widget.secretariatUid,
      updatedByName: widget.secretariatName,
    );

    if (!mounted) return;
    if (ok) {
      _statusNoteController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newValue
                ? 'Hub status updated to OPEN.'
                : 'Hub status updated to CLOSED.',
          ),
        ),
      );
    }
  }

  Future<void> _handlePostShiftNote() async {
    final provider = context.read<HubManagementProvider>();
    final ok = await provider.postShiftNote(
      authorUid: widget.secretariatUid,
      authorName: widget.secretariatName,
      message: _shiftNoteController.text,
    );

    if (!mounted) return;
    if (ok) {
      _shiftNoteController.clear();
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shift handover note posted.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HubManagementProvider>();
    final summary = provider.summary;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Secretariat Dashboard'),
        actions: [
          IconButton(
            key: const Key('refresh_dashboard_button'),
            tooltip: 'Refresh Dashboard',
            onPressed: provider.isLoading ? null : provider.loadDashboard,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            key: const Key('secretariat_logout_button'),
            tooltip: 'Log Out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Log Out'),
                  content: const Text('Are you sure you want to log out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Log Out'),
                    ),
                  ],
                ),
              );

              if (confirmed != true || !context.mounted) return;

              try {
                await context.read<AuthProvider>().logout();
                if (!context.mounted) return;
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/', (route) => false);
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unable to log out. Please try again.'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: provider.loadDashboard,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. Live Hub Operational Status Card
            Card(
              elevation: 2,
              color: summary.isOpen ? Colors.green.shade50 : Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          summary.isOpen ? Icons.door_front_door : Icons.lock,
                          color: summary.isOpen
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                summary.isOpen
                                    ? 'FCSIT Hub is OPEN'
                                    : 'FCSIT Hub is CLOSED',
                                key: const Key('hub_status_heading'),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: summary.isOpen
                                      ? Colors.green.shade900
                                      : Colors.red.shade900,
                                ),
                              ),
                              Text(
                                summary.statusNote,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          key: const Key('hub_open_switch'),
                          value: summary.isOpen,
                          onChanged: provider.isLoading
                              ? null
                              : _handleStatusToggle,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('hub_status_note_field'),
                      controller: _statusNoteController,
                      decoration: const InputDecoration(
                        labelText: 'Optional Status Notice (before toggling)',
                        hintText: 'e.g. Closed 1pmâ€“2pm for prayer break',
                        border: OutlineInputBorder(),
                        isDense: true,
                        filled: true,
                        fillColor: Colors.white,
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
                  child: Text(
                    provider.errorMessage!,
                    style: TextStyle(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              ),
            ],

            // 2. KPI Summary Grid
            const SizedBox(height: 16),
            Text(
              'Live Hub Operations Overview',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildKpiCard(
                    context,
                    key: const Key('kpi_occupancy_card'),
                    icon: Icons.people_alt_outlined,
                    label: 'Checked-In Occupancy',
                    value:
                        '${summary.activeCheckedInCount} / ${summary.totalSpacesCount}',
                    accentColor: Colors.blue.shade700,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildKpiCard(
                    context,
                    key: const Key('kpi_bookings_card'),
                    icon: Icons.event_available_outlined,
                    label: 'Pending Bookings',
                    value: '${summary.pendingBookingsCount}',
                    accentColor: Colors.orange.shade800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildKpiCard(
                    context,
                    key: const Key('kpi_prints_card'),
                    icon: Icons.print_outlined,
                    label: 'Pending Print Jobs',
                    value: '${summary.pendingPrintsCount}',
                    accentColor: Colors.purple.shade700,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildKpiCard(
                    context,
                    key: const Key('kpi_utilization_card'),
                    icon: Icons.pie_chart_outline,
                    label: 'Space Utilization',
                    value: '${(provider.occupancyRate * 100).round()}%',
                    accentColor: Colors.teal.shade700,
                  ),
                ),
              ],
            ),

            // 3. Quick Actions
            const SizedBox(height: 20),
            Text(
              'Secretariat Quick Actions',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                key: const Key('nav_entrance_verification_btn'),
                onPressed: _navigateToEntranceVerification,
                icon: const Icon(Icons.verified_user_outlined),
                label: const Text('Verify Student Entrance'),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      key: const Key('nav_booking_approvals_btn'),
                      onPressed:
                          widget.onOpenBookingApprovals ??
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const BookingApprovalsScreen(),
                              ),
                            );
                          },
                      icon: const Icon(Icons.checklist),
                      label: const Text('Booking Approvals'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      key: const Key('nav_print_queue_btn'),
                      onPressed:
                          widget.onOpenPrintQueue ??
                          () {
                            Navigator.of(context).pushNamed('/print-queue');
                          },
                      icon: const Icon(Icons.local_printshop_outlined),
                      label: const Text('Print Queue'),
                    ),
                  ),
                ),
              ],
            ),

            // 4. On-Duty Shift Handover Notes
            const SizedBox(height: 24),
            Text(
              'Shift Handover Notes',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('shift_note_input'),
                    controller: _shiftNoteController,
                    decoration: const InputDecoration(
                      labelText: 'Add shift note for next Secretariat...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    key: const Key('post_shift_note_button'),
                    onPressed: provider.isLoading ? null : _handlePostShiftNote,
                    child: const Text('Post'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<ShiftHandoverNote>>(
              stream: provider.shiftNotesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                final notes = snapshot.data ?? [];
                if (notes.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No shift handover notes posted yet.'),
                    ),
                  );
                }

                return Column(
                  children: notes.map((note) {
                    final formatted = DateFormat('dd MMM, hh:mm a')
                        .format(note.createdAt);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.note_alt_outlined),
                        ),
                        title: Text(note.message),
                        subtitle: Text('${note.authorName} â€¢ $formatted'),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard(
    BuildContext context, {
    required Key key,
    required IconData icon,
    required String label,
    required String value,
    required Color accentColor,
  }) {
    return Card(
      key: key,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accentColor, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold, color: accentColor),
            ),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
