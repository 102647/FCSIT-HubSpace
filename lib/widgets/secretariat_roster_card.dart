import 'package:flutter/material.dart';

Future<void> showSecretariatRosterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: const SecretariatRosterCard(),
            );
          },
        ),
      );
    },
  );
}

class SecretariatRosterCard extends StatefulWidget {
  const SecretariatRosterCard({super.key});

  @override
  State<SecretariatRosterCard> createState() => _SecretariatRosterCardState();
}

class _SecretariatRosterCardState extends State<SecretariatRosterCard> {
  static const List<String> _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  static const List<String> _slots = [
    '8:00 - 9:00',
    '9:00 - 10:00',
    '10:00 - 11:00',
    '11:00 - 12:00',
    '12:00 - 13:00',
    '13:00 - 14:00',
    '14:00 - 15:00',
    '15:00 - 16:00',
    '16:00 - 17:00',
  ];

  static const Map<String, Map<String, List<String>>> _roster = {
    '8:00 - 9:00': {
      'Monday': ['ZIRAH', 'Ameer'],
      'Tuesday': ['velerry', 'Puteri'],
      'Wednesday': ['Jennifer', 'Easter'],
      'Thursday': ['Jennifer', 'Badrun'],
      'Friday': ['Nur Izzati', 'Ali'],
    },
    '9:00 - 10:00': {
      'Monday': ['ZIRAH', 'Ali'],
      'Tuesday': ['velerry', 'Puteri'],
      'Wednesday': ['Jennifer', 'Easter'],
      'Thursday': ['Ali', 'Easter'],
      'Friday': ['Nur Izzati', 'Ali'],
    },
    '10:00 - 11:00': {
      'Monday': ['Badrun', 'Irman'],
      'Tuesday': ['Ain', 'Badrun'],
      'Wednesday': ['Jennifer', 'Najwa'],
      'Thursday': ['Easter', 'P'],
      'Friday': ['Ain', 'Ameer'],
    },
    '11:00 - 12:00': {
      'Monday': ['ZIRAH', 'Irman'],
      'Tuesday': ['Badrun', 'Najwa'],
      'Wednesday': ['Afiq', 'P'],
      'Thursday': ['Ameer', 'P'],
      'Friday': ['Ain', 'Ameer'],
    },
    '12:00 - 13:00': {
      'Monday': ['Nigel', 'NISA'],
      'Tuesday': ['Najwa', 'Farwizah'],
      'Wednesday': ['Afiq', 'Alyaa'],
      'Thursday': ['Puteri', 'intan'],
      'Friday': ['Afiq', 'Farwizah'],
    },
    '13:00 - 14:00': {
      'Monday': ['Nigel', 'NISA'],
      'Tuesday': ['Chin', 'Farwizah'],
      'Wednesday': ['Cassandra', 'intan'],
      'Thursday': ['Farwizah', 'Alyaa'],
      'Friday': ['Afiq', 'Alyaa'],
    },
    '14:00 - 15:00': {
      'Monday': ['Nigel', 'James'],
      'Tuesday': ['Chin', 'NISA'],
      'Wednesday': ['James', 'intan'],
      'Thursday': ['Alyaa', 'Easter'],
      'Friday': ['velerry', 'NISA'],
    },
    '15:00 - 16:00': {
      'Monday': ['Cassandra', 'James'],
      'Tuesday': ['Chin', 'ZIRAH'],
      'Wednesday': ['James', 'intan'],
      'Thursday': ['Irman', 'Nur Izzati'],
      'Friday': ['Nigel', 'velerry'],
    },
    '16:00 - 17:00': {
      'Monday': ['Cassandra', 'Nur Izzati'],
      'Tuesday': ['Chin', 'Ain'],
      'Wednesday': ['Cassandra', 'Ameer'],
      'Thursday': ['Irman', 'Puteri'],
      'Friday': ['Nigel', 'P'],
    },
  };

  static const Map<String, Color> _dayAccents = {
    'Monday': Color(0xFF5B8DEF),
    'Tuesday': Color(0xFF8B5CF6),
    'Wednesday': Color(0xFF10B981),
    'Thursday': Color(0xFFF59E0B),
    'Friday': Color(0xFFEC4899),
  };

  static const TextStyle _standardNameStyle = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    height: 1.2,
  );

  late int _selectedDayIndex;

  @override
  void initState() {
    super.initState();
    final weekday = DateTime.now().weekday;
    _selectedDayIndex = (weekday >= 1 && weekday <= 5) ? weekday - 1 : 0;
  }

  String? _currentSlot() {
    final now = DateTime.now();
    final weekday = now.weekday;
    if (weekday < 1 || weekday > 5) return null;
    if (now.hour < 8 || now.hour >= 17) return null;
    return _slots[now.hour - 8];
  }

  @override
  Widget build(BuildContext context) {
    final selectedDay = _days[_selectedDayIndex];
    final accent =
        _dayAccents[selectedDay] ?? Theme.of(context).colorScheme.primary;
    final activeSlot = _currentSlot();
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.14),
            theme.colorScheme.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_days.length, (index) {
                final day = _days[index];
                final dayColor = _dayAccents[day] ?? accent;
                final isSelected = _selectedDayIndex == index;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      day.substring(0, 3),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : dayColor,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: dayColor,
                    backgroundColor: dayColor.withValues(alpha: 0.10),
                    side: BorderSide(color: dayColor.withValues(alpha: 0.45)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    showCheckmark: false,
                    onSelected: (_) =>
                        setState(() => _selectedDayIndex = index),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 14),
          ..._slots.map((slot) {
            final names = _roster[slot]?[selectedDay] ?? const <String>[];
            final isNow =
                activeSlot == slot &&
                DateTime.now().weekday - 1 == _selectedDayIndex;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isNow
                    ? accent.withValues(alpha: 0.18)
                    : theme.colorScheme.surface.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isNow ? accent : accent.withValues(alpha: 0.18),
                  width: isNow ? 1.6 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      slot,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: names.map((name) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(name, style: _standardNameStyle),
                        );
                      }).toList(),
                    ),
                  ),
                  if (isNow) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Now',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
