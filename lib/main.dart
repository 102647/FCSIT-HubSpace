import 'package:flutter/material.dart';

void main() {
  runApp(const HubSpaceApp());
}

class HubSpaceApp extends StatelessWidget {
  const HubSpaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FCSIT HubSpace',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2457A7),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FB),
      ),
      home: const SpaceAvailabilityScreen(),
    );
  }
}

class Space {
  final String id;
  final String status;
  final int capacity;

  const Space({
    required this.id,
    required this.status,
    this.capacity = 4,
  });

  String get type => 'Table';
}

class SpaceAvailabilityScreen extends StatefulWidget {
  const SpaceAvailabilityScreen({super.key});

  @override
  State<SpaceAvailabilityScreen> createState() =>
      _SpaceAvailabilityScreenState();
}

class _SpaceAvailabilityScreenState
    extends State<SpaceAvailabilityScreen> {
  String viewMode = 'Floor Plan';
  String selectedType = 'All';
  String selectedStatus = 'All';
  String selectedCapacity = 'Any';
  int selectedIndex = 0;

  final List<Space> spaces = const [
    Space(id: 'T01', status: 'Available'),
    Space(id: 'T02', status: 'Occupied'),
    Space(id: 'T03', status: 'Available'),
    Space(id: 'T04', status: 'Maintenance'),
    Space(id: 'T05', status: 'Available'),
    Space(id: 'T06', status: 'Occupied'),
    Space(id: 'T07', status: 'Reserved'),
    Space(id: 'T08', status: 'Available'),
    Space(id: 'T09', status: 'Available'),
    Space(id: 'T10', status: 'Available'),
  ];

  int get availableCount =>
      spaces.where((s) => s.status == 'Available').length;

  Color statusColor(String status) {
    switch (status) {
      case 'Available':
        return Colors.green.shade700;
      case 'Occupied':
        return Colors.red.shade700;
      case 'Reserved':
        return Colors.orange.shade800;
      case 'Maintenance':
        return Colors.blueGrey.shade700;
      default:
        return Colors.grey;
    }
  }

  IconData statusIcon(String status) {
    switch (status) {
      case 'Available':
        return Icons.check_circle;
      case 'Occupied':
        return Icons.person;
      case 'Reserved':
        return Icons.event_available;
      case 'Maintenance':
        return Icons.build;
      default:
        return Icons.help;
    }
  }

  List<Space> get filteredSpaces {
    return spaces.where((space) {
      final typeMatch =
          selectedType == 'All' || space.type == selectedType;

      final statusMatch =
          selectedStatus == 'All' || space.status == selectedStatus;

      final capacityMatch = selectedCapacity == 'Any' ||
          (selectedCapacity == '4+' && space.capacity >= 4) ||
          (selectedCapacity == '6+' && space.capacity >= 6) ||
          (selectedCapacity == '8+' && space.capacity >= 8);

      return typeMatch && statusMatch && capacityMatch;
    }).toList();
  }

  void showSpaceDetails(Space space) {
    showDialog(
      context: context,
      builder: (context) {
        final color = statusColor(space.status);

        return AlertDialog(
          title: Text(space.id),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Space type: Table'),
              const SizedBox(height: 8),
              Text('Capacity: ${space.capacity}'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(statusIcon(space.status), color: color),
                  const SizedBox(width: 8),
                  Text(
                    space.status,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

Widget buildTable(Space space) {
  final color = statusColor(space.status);

  return InkWell(
    onTap: () => showSpaceDetails(space),
    borderRadius: BorderRadius.circular(10),
    child: Container(
      width: 112,
      height: 84,
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            space.id,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 2),
          Icon(statusIcon(space.status), color: color, size: 17),
          const SizedBox(height: 2),
          Text(
            space.status,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}


  Widget buildTableRow(List<String> ids) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: ids.map((id) {
        final space = spaces.firstWhere((s) => s.id == id);
        return Padding(
          padding: const EdgeInsets.all(6),
          child: buildTable(space),
        );
      }).toList(),
    );
  }

  Widget buildFixedArea(String label, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blueGrey.shade300),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.blueGrey.shade800),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget buildFloorPlan() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          const Text(
            'STUDENT HUB',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 18),

          // Four tables on the left and upper-right arrangement.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    for (final id in ['T01', 'T02', 'T03', 'T04'])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: buildTable(
                          spaces.firstWhere((s) => s.id == id),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    buildTableRow(['T05', 'T06']),
                    buildTableRow(['T07']),
                    buildTableRow(['T08', 'T09']),
                    buildTableRow(['T10']),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          buildFixedArea('ENTRANCE', Icons.door_front_door),
          const SizedBox(height: 12),
          Text(
            'Tap any table to view its details.',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildLegend() {
    final statuses = [
      'Available',
      'Occupied',
      'Reserved',
      'Maintenance',
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: statuses.map((status) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              statusIcon(status),
              color: statusColor(status),
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(status, style: const TextStyle(fontSize: 11)),
          ],
        );
      }).toList(),
    );
  }

  Widget buildDropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: const OutlineInputBorder(),
      ),
      items: options.map((option) {
        return DropdownMenuItem(
          value: option,
          child: Text(option),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  Widget buildListView() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: buildDropdown(
                'Type',
                selectedType,
                ['All', 'Table'],
                (value) => setState(() => selectedType = value!),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: buildDropdown(
                'Capacity',
                selectedCapacity,
                ['Any', '4+', '6+', '8+'],
                (value) => setState(() => selectedCapacity = value!),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        buildDropdown(
          'Status',
          selectedStatus,
          [
            'All',
            'Available',
            'Occupied',
            'Reserved',
            'Maintenance',
          ],
          (value) => setState(() => selectedStatus = value!),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Text('${filteredSpaces.length} spaces found'),
        ),
        const SizedBox(height: 8),
        if (filteredSpaces.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No spaces match your filter.'),
          )
        else
          ...filteredSpaces.map((space) {
            final color = statusColor(space.status);

            return Card(
              color: Colors.white,
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.table_restaurant),
                ),
                title: Text(
                  space.id,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Table • Capacity: ${space.capacity}',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(statusIcon(space.status), color: color),
                    Text(
                      space.status,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                onTap: () => showSpaceDetails(space),
              ),
            );
          }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2457A7),
        foregroundColor: Colors.white,
        title: const Text(
          'FCSIT HubSpace',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Space Availability',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Find an available space at the Student Hub.',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF2457A7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.meeting_room,
                    color: Colors.white,
                    size: 36,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      '$availableCount of ${spaces.length} spaces available',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            buildLegend(),
            const SizedBox(height: 18),

            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'Floor Plan',
                  label: Text('Floor Plan'),
                  icon: Icon(Icons.grid_view),
                ),
                ButtonSegment(
                  value: 'List',
                  label: Text('List View'),
                  icon: Icon(Icons.list),
                ),
              ],
              selected: {viewMode},
              onSelectionChanged: (selection) {
                setState(() => viewMode = selection.first);
              },
            ),

            const SizedBox(height: 16),
            if (viewMode == 'Floor Plan')
              buildFloorPlan()
            else
              buildListView(),

            const SizedBox(height: 16),
            Center(
              child: Text(
                'Prototype sample data • Not live',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            label: 'Assistant',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_outline),
            label: 'Hub Info',
          ),
        ],
      ),
    );
  }
}
