import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'core/app_colors.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'repositories/auth_repository.dart';
import 'screens/auth/login_screen.dart';
import 'providers/booking_lifecycle_provider.dart';
import 'repositories/booking_lifecycle_repository.dart';
import 'screens/auth/register_screen.dart';
import 'screens/student/check_in_screen.dart';
import 'screens/student/notifications_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthRepository())),
        ChangeNotifierProvider(
          create: (_) => BookingLifecycleProvider(BookingLifecycleRepository()),
        ),
      ],
      child: const HubSpaceApp(),
    ),
  );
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
          seedColor: AppColors.primary,
          primary: AppColors.primary,
        ),
        scaffoldBackgroundColor: AppColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE6EAF0)),
          ),
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/check-in': (_) => const CheckInScreen(),
        '/notifications': (_) => const NotificationsScreen(),
        // TEMPORARY: replace with the role-based home screen.
        '/home': (_) => const SpaceAvailabilityScreen(),
      },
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
}

class SpaceAvailabilityScreen extends StatefulWidget {
  const SpaceAvailabilityScreen({super.key});

  @override
  State<SpaceAvailabilityScreen> createState() =>
      _SpaceAvailabilityScreenState();
}

class _SpaceAvailabilityScreenState
    extends State<SpaceAvailabilityScreen> {
  String selectedStatus = 'All';
String selectedCapacity = 'Any';
int selectedIndex = 0;

  final List<Space> spaces = const [
  Space(id: 'T01', status: 'Available', capacity: 8),
  Space(id: 'T02', status: 'Occupied', capacity: 8),
  Space(id: 'T03', status: 'Available', capacity: 8),
  Space(id: 'T04', status: 'Maintenance', capacity: 8),
  Space(id: 'T05', status: 'Available', capacity: 4),
  Space(id: 'T06', status: 'Occupied', capacity: 4),
  Space(id: 'T07', status: 'Reserved', capacity: 4),
  Space(id: 'T08', status: 'Available', capacity: 4),
  Space(id: 'T09', status: 'Available', capacity: 4),
];

  int get availableCount =>
      spaces.where((space) => space.status == 'Available').length;

  Color statusColor(String status) {
    switch (status) {
      case 'Available':
        return AppColors.available;
      case 'Occupied':
        return AppColors.occupied;
      case 'Reserved':
        return AppColors.reserved;
      case 'Maintenance':
        return AppColors.maintenance;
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
        return Icons.help_outline;
    }
  }

  List<Space> get filteredSpaces {
  return spaces.where((space) {
    final statusMatch =
        selectedStatus == 'All' || space.status == selectedStatus;

    final capacityMatch = selectedCapacity == 'Any' ||
        space.capacity >= int.parse(selectedCapacity);

    return statusMatch && capacityMatch;
  }).toList();
}

  bool matchesFilter(Space space) {
    return filteredSpaces.any((item) => item.id == space.id);
  }

  void resetFilters() {
  setState(() {
    selectedCapacity = 'Any';
    selectedStatus = 'All';
  });
}

  void showSpaceDetails(Space space) {
    final color = statusColor(space.status);

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                space.id,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 18),
              _detailRow(Icons.table_restaurant, 'Space type', 'Table'),
              const SizedBox(height: 14),
              _detailRow(
                Icons.people_outline,
                'Capacity',
                '${space.capacity} seats',
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(statusIcon(space.status), color: color),
                  const SizedBox(width: 12),
                  const Text(
                    'Current status',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const Spacer(),
                  Text(
                    space.status,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 12),
        Text(label),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget buildChair(double scale) {
    return Container(
      width: 11 * scale,
      height: 11 * scale,
      decoration: BoxDecoration(
        color: const Color(0xFFD9E0EB),
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFF8996A9),
          width: scale,
        ),
      ),
    );
  }

  Widget buildTable(Space space, double scale) {
    final color = statusColor(space.status);
    final selected = matchesFilter(space);

    if (!selected) {
      return SizedBox(width: 102 * scale, height: 116 * scale);
    }

    return Semantics(
      button: true,
      label: '${space.id}, ${space.status}, ${space.capacity} seats',
      child: InkWell(
        onTap: () => showSpaceDetails(space),
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 102 * scale,
          height: 116 * scale,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  space.capacity == 8 ? 4 : 2,
                  (index) => Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4 * scale),
                    child: buildChair(scale),
                  ),
                ),
              ),
              SizedBox(height: 4 * scale),
              Container(
                width: 88 * scale,
                height: 56 * scale,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  border: Border.all(color: color, width: 1.6 * scale),
                  borderRadius: BorderRadius.circular(9 * scale),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.table_restaurant,
                      size: 16 * scale,
                      color: const Color(0xFF42516A),
                    ),
                    SizedBox(height: scale),
                    Text(
                      space.id,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13 * scale,
                        height: 1.0,
                      ),
                    ),
                    Icon(
                      statusIcon(space.status),
                      size: 13 * scale,
                      color: color,
                    ),
                  ],
                ),
              ),
              SizedBox(height: 4 * scale),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  space.capacity == 8 ? 4 : 2,
                  (index) => Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4 * scale),
                    child: buildChair(scale),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildFloorPlan() {
    final leftTables = ['T04', 'T03', 'T02', 'T01'];
    final rightRows = [
      ['T05', 'T06'],
      ['T07', 'T08'],
      ['T09'],
    ];

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 18,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E7EF)),
      ),
      child: Column(
        children: [
          const Text(
            'STUDENT HUB',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              color: AppColors.primary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              // The right column places two 102 px tables side by side.
              // Scale both columns together when their combined layout needs
              // more width than the available floor-plan area.
              final scale = (constraints.maxWidth / (102 * 4))
                  .clamp(0.0, 1.0)
                  .toDouble();

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: leftTables.map((id) {
                        final space =
                            spaces.firstWhere((item) => item.id == id);
                        return buildTable(space, scale);
                      }).toList(),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: rightRows.map((row) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: row.map((id) {
                            final space =
                                spaces.firstWhere((item) => item.id == id);
                            return Flexible(
                              child: buildTable(space, scale),
                            );
                          }).toList(),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFE9EDF3),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFD5DDE8)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.door_front_door, color: AppColors.primary),
                SizedBox(width: 10),
                Text(
                  'ENTRANCE',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Select a table to view its details.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildLegend() {
    const statuses = [
      'Available',
      'Occupied',
      'Reserved',
      'Maintenance',
    ];

    return Wrap(
      spacing: 14,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: statuses.map((status) {
        final color = statusColor(status);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(statusIcon(status), color: color, size: 16),
            const SizedBox(width: 5),
            Text(
              status,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF45546B),
              ),
            ),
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
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCE2EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCE2EB)),
        ),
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

  Widget buildFilters() {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Filter spaces',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          TextButton.icon(
            onPressed: resetFilters,
            icon: const Icon(Icons.refresh, size: 17),
            label: const Text('Reset'),
          ),
        ],
      ),
      Row(
        children: [
          Expanded(
            child: buildDropdown(
              'Minimum capacity',
              selectedCapacity,
              ['Any', '1', '2', '3', '4', '5', '6', '7', '8'],
              (value) => setState(() => selectedCapacity = value!),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: buildDropdown(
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
          ),
        ],
      ),
    ],
  );
}

  Widget buildSummary() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.meeting_room_outlined,
            color: Colors.white,
            size: 34,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$availableCount of ${spaces.length} tables available',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Current space overview',
                  style: TextStyle(
                    color: Color(0xFFDCE8FF),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPrototypeNotice() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.info_outline, size: 14, color: Colors.grey),
        const SizedBox(width: 5),
        Text(
          'Prototype sample data • Not live',
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FCSIT HubSpace',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.notifications_none),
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
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: Color(0xFF202B3C),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Find an available space at the Student Hub.',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 18),
            buildSummary(),
            const SizedBox(height: 18),
            buildLegend(),
            const SizedBox(height: 18),
            buildFilters(),
            const SizedBox(height: 16),
           Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    const Text(
      'Floor plan',
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 16,
      ),
    ),
    Text(
      '${filteredSpaces.length} found',
      style: TextStyle(
        color: Colors.grey.shade600,
        fontSize: 12,
      ),
    ),
  ],
),
const SizedBox(height: 12),
buildFloorPlan(),
            const SizedBox(height: 16),
            buildPrototypeNotice(),
            const SizedBox(height: 12),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          if (index == 0) {
            setState(() => selectedIndex = index);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'This section will be connected during app integration.',
                ),
              ),
            );
          }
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
