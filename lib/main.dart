import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'screens/student/book_space_screen.dart';
import 'screens/student/my_bookings_screen.dart';
import 'firebase_options.dart';
import 'core/app_colors.dart';
import 'providers/booking_provider.dart';
import 'providers/ai_provider.dart';
import 'providers/auth_provider.dart';
import 'repositories/auth_repository.dart';
import 'screens/auth/login_screen.dart';
import 'providers/booking_lifecycle_provider.dart';
import 'repositories/booking_lifecycle_repository.dart';
import 'screens/auth/register_screen.dart';
import 'screens/student/check_in_screen.dart';
import 'screens/student/notifications_screen.dart';
import 'screens/student/student_dashboard_screen.dart';
import 'screens/student/settings_screen.dart';
import 'providers/hub_management_provider.dart';
import 'screens/secretariat/secretariat_dashboard_screen.dart';
import 'screens/student/ask_ai_screen.dart';
import 'providers/print_provider.dart';
import 'screens/secretariat/print_queue_screen.dart';
import 'screens/student/print_request_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  if (useEmulators) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'demo-api-key',
        appId: '1:1234567890:web:1234567890abcdef',
        messagingSenderId: '1234567890',
        projectId: 'demo-fcsit-hubspace',
      ),
    );

    final emulatorHost =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';

    await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);

    FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);

    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: false,
    );

    debugPrint('LOCAL FIREBASE EMULATOR MODE ACTIVE');
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  // App Check protects the AI calls. It is not supported on Windows.
  if (!useEmulators &&
      (kIsWeb || defaultTargetPlatform != TargetPlatform.windows)) {
    await FirebaseAppCheck.instance.activate(
      providerWeb: kDebugMode
          ? WebDebugProvider()
          : ReCaptchaEnterpriseProvider(
              '6LdC7U4uAAAAAPEFmDhL1rIiKTirEsHrD9VgisMr',
            ),
      providerAndroid: const AndroidDebugProvider(), // development only
      providerApple: const AppleDebugProvider(),
    );
  }
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthRepository())),
        ChangeNotifierProvider(create: (_) => PrintProvider()),
        ChangeNotifierProvider(
          create: (_) => BookingLifecycleProvider(BookingLifecycleRepository()),
        ),
        ChangeNotifierProvider(create: (_) => BookingProvider()),
        ChangeNotifierProvider(create: (_) => AiProvider()),
      ],
      child: const HubSpaceApp(),
    ),
  );
}

class HubSpaceApp extends StatelessWidget {
  const HubSpaceApp({super.key, this.initialSpaces});
  // Optional test data keeps widget tests independent from Firebase.
  final List<Space>? initialSpaces;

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
      // Widget tests pass initialSpaces and skip the login screen.
      initialRoute: initialSpaces != null ? '/home' : '/',
      routes: {
        '/': (_) => initialSpaces == null
            ? const LoginScreen()
            : SpaceAvailabilityScreen(initialSpaces: initialSpaces),
        '/register': (_) => const RegisterScreen(),
        '/check-in': (_) => const CheckInScreen(),
        '/notifications': (_) => const NotificationsScreen(),
        '/home': (_) => initialSpaces == null
            ? const StudentDashboardScreen()
            : SpaceAvailabilityScreen(initialSpaces: initialSpaces),
        '/availability': (_) =>
            SpaceAvailabilityScreen(initialSpaces: initialSpaces),
        '/settings': (_) => const SettingsScreen(),
        '/secretariat': (context) {
          final user = context.read<AuthProvider>().user;
          return ChangeNotifierProvider(
            create: (_) => HubManagementProvider(),
            child: SecretariatDashboardScreen(
              secretariatUid: user?.uid ?? 'secretariat_demo',
              secretariatName: user?.name.trim().isNotEmpty == true
                  ? user!.name
                  : 'Secretariat On-Duty',
            ),
          );
        },
        '/print-request': (_) => const PrintRequestScreen(),
        '/print-queue': (_) => const PrintQueueScreen(),
      },
    );
  }
}

class Space {
  final String id;
  final String name;
  final String status;
  final int capacity;
  final String type;
  const Space({
    required this.id,
    required this.name,
    required this.status,
    required this.capacity,
    required this.type,
  });
  factory Space.fromFirestore(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data()!;
    return Space(
      id: document.id,
      name: data['name'] as String? ?? document.id,
      status: data['status'] as String? ?? 'Available',
      capacity: (data['capacity'] as num?)?.toInt() ?? 4,
      type: data['type'] as String? ?? 'Table',
    );
  }
}

class SpaceAvailabilityScreen extends StatefulWidget {
  const SpaceAvailabilityScreen({super.key, this.initialSpaces});
  final List<Space>? initialSpaces;

  @override
  State<SpaceAvailabilityScreen> createState() =>
      _SpaceAvailabilityScreenState();
}

class _SpaceAvailabilityScreenState extends State<SpaceAvailabilityScreen> {
  String selectedStatus = 'All';
  String selectedCapacity = 'Any';
  int selectedIndex = 1;
  bool isLoading = true;
  List<Space> spaces = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? spacesSubscription;
  String? firestoreError;

  @override
  void initState() {
    super.initState();
    if (widget.initialSpaces != null) {
      spaces = List<Space>.of(widget.initialSpaces!);
      isLoading = false;
      return;
    }
    spacesSubscription = FirebaseFirestore.instance
        .collection('spaces')
        .snapshots()
        .listen(
          (snapshot) {
            final loadedSpaces = snapshot.docs
                .map((document) => Space.fromFirestore(document))
                .toList();
            loadedSpaces.sort((a, b) => a.id.compareTo(b.id));
            if (!mounted) return;
            setState(() {
              spaces = loadedSpaces;
              firestoreError = null;
              isLoading = false;
            });
          },
          onError: (error) {
            debugPrint('Firestore error: $error');
            if (!mounted) return;
            setState(() {
              firestoreError = error.toString();
              isLoading = false;
            });
          },
        );
  }

  @override
  void dispose() {
    spacesSubscription?.cancel();
    super.dispose();
  }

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
      final capacityMatch =
          selectedCapacity == 'Any' ||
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

  Future<void> showBookingMenu() async {
    final selectedPage = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Booking Management',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: const Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primary,
                  ),
                  title: const Text('Book a Table'),
                  subtitle: const Text('Make a new table reservation'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.pop(sheetContext, 1);
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.calendar_month,
                    color: AppColors.primary,
                  ),
                  title: const Text('My Bookings'),
                  subtitle: const Text('View and manage your reservations'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.pop(sheetContext, 2);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    if (selectedPage == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const BookSpaceScreen()),
      );
    } else if (selectedPage == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const MyBookingsScreen()),
      );
    }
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
                    style: TextStyle(color: color, fontWeight: FontWeight.bold),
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
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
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
        border: Border.all(color: const Color(0xFF8996A9), width: scale),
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

  Widget buildFloorPlanSpace(String id, double scale) {
    final matchingSpaces = spaces.where((item) => item.id == id);
    if (matchingSpaces.isEmpty) {
      return SizedBox(width: 102 * scale, height: 116 * scale);
    }
    return buildTable(matchingSpaces.first, scale);
  }

  Widget buildFloorPlan() {
    final leftTables = ['T04', 'T03', 'T02', 'T01'];
    final rightRows = [
      ['T05', 'T06'],
      ['T07', 'T08'],
      ['T09'],
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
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
                      children: leftTables
                          .map((id) => buildFloorPlanSpace(id, scale))
                          .toList(),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: rightRows.map((row) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: row
                              .map(
                                (id) => Flexible(
                                  child: buildFloorPlanSpace(id, scale),
                                ),
                              )
                              .toList(),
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
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget buildLegend() {
    const statuses = ['Available', 'Occupied', 'Reserved', 'Maintenance'];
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
              style: const TextStyle(fontSize: 11, color: Color(0xFF45546B)),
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
        return DropdownMenuItem(value: option, child: Text(option));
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
              child: buildDropdown('Minimum capacity', selectedCapacity, [
                'Any',
                '1',
                '2',
                '3',
                '4',
                '5',
                '6',
                '7',
                '8',
              ], (value) => setState(() => selectedCapacity = value!)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: buildDropdown('Status', selectedStatus, [
                'All',
                'Available',
                'Occupied',
                'Reserved',
                'Maintenance',
              ], (value) => setState(() => selectedStatus = value!)),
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
                  style: TextStyle(color: Color(0xFFDCE8FF), fontSize: 12),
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
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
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
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none),
            onPressed: () => Navigator.pushNamed(context, '/notifications'),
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
            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (firestoreError != null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Unable to load space availability. Please check your connection.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red),
                ),
              )
            else if (spaces.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No spaces found.')),
              )
            else ...[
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
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    '${filteredSpaces.length} found',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              buildFloorPlan(),
              const SizedBox(height: 16),
            ],
            buildPrototypeNotice(),
            const SizedBox(height: 12),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          if (index == 0) {
            Navigator.pushReplacementNamed(context, '/home');
          } else if (index == 1) {
            setState(() => selectedIndex = 1);
          } else if (index == 2) {
            showBookingMenu();
          } else if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AskAiScreen()),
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
            icon: Icon(Icons.table_chart_outlined),
            selectedIcon: Icon(Icons.table_chart),
            label: 'Availability',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Booking',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            label: 'Ask AI',
          ),
        ],
      ),
    );
  }
}
