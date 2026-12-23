import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/print_request.dart';

class PrintQueueScreen extends StatefulWidget {
  const PrintQueueScreen({super.key});

  @override
  State<PrintQueueScreen> createState() => _PrintQueueScreenState();
}

class _PrintQueueScreenState extends State<PrintQueueScreen> {
  String _selectedFilter = 'All';
  static const List<String> _filters = [
    'All',
    'Pending',
    'Ready for Collection',
    'Completed',
  ];

  Color _statusColor(String status) {
    switch (status) {
      case 'Ready for Collection':
        return Colors.blue;
      case 'Completed':
        return Colors.green;
      case 'Pending':
      default:
        return Colors.orange;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'Ready for Collection':
        return Icons.inventory_2_outlined;
      case 'Completed':
        return Icons.check_circle_outline;
      case 'Pending':
      default:
        return Icons.schedule;
    }
  }

  Future<void> _updateStatus(String docId, String newStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection('printRequests')
          .doc(docId)
          .update({'status': newStatus});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status updated to "$newStatus".')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update status. Check your connection.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Print Queue',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: _filters.map((filter) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: _selectedFilter == filter,
                    onSelected: (_) {
                      setState(() => _selectedFilter = filter);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('printRequests')
                  .orderBy('createdAt', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Unable to load print queue. Check your connection or Firestore rules.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  );
                }

                final allJobs = (snapshot.data?.docs ?? [])
                    .map((doc) => PrintRequest.fromFirestore(doc))
                    .toList();

                final jobs = _selectedFilter == 'All'
                    ? allJobs
                    : allJobs
                        .where((job) => job.status == _selectedFilter)
                        .toList();

                if (jobs.isEmpty) {
                  return const Center(
                    child: Text('No print requests in this queue.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: jobs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final job = jobs[index];
                    final color = _statusColor(job.status);

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  backgroundColor: color.withValues(alpha: 0.14),
                                  child: Text(
                                    '#${index + 1}',
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        job.fileName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${job.copies}x '
                                        '${job.colorMode == "color" ? "Color" : "Black & White"} '
                                        '• Est. RM ${job.feeEstimate.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          color: Colors.grey.shade700,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Chip(
                                  avatar: Icon(
                                    _statusIcon(job.status),
                                    size: 16,
                                    color: color,
                                  ),
                                  label: Text(
                                    job.status,
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                  backgroundColor: color.withValues(alpha: 0.1),
                                  side: BorderSide.none,
                                ),
                              ],
                            ),
                            if (job.status != 'Completed') ...[
                              const Divider(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (job.status == 'Pending')
                                    FilledButton.tonalIcon(
                                      onPressed: () => _updateStatus(
                                        job.id,
                                        'Ready for Collection',
                                      ),
                                      icon: const Icon(
                                        Icons.inventory_2_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Ready for Collection'),
                                    ),
                                  const SizedBox(width: 8),
                                  FilledButton.icon(
                                    onPressed: () => _updateStatus(
                                      job.id,
                                      'Completed',
                                    ),
                                    icon: const Icon(Icons.check, size: 18),
                                    label: const Text('Completed'),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
