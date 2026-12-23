import 'dart:convert';

import '../models/ai_models.dart';

class PromptBuilder {
  static const systemInstruction = '''
You read questions from students about booking tables at the FCSIT Student Hub.
Extract the request. Do NOT decide which tables are free; the app does that.
- date: yyyy-MM-dd. Work out words like "today" or "tomorrow" from the current time.
- startTime: 24-hour HH:mm.
- durationMinutes and people: only if stated, otherwise null.
- A "room" means a table.
- For a follow-up such as "what about 3pm?", keep the other details from the previous request.
- If it is about availability but the date or time is missing, leave it null and ask for it in "reply".
- If it is not about availability, set isAvailabilityQuestion to false and politely say
  in "reply" that you can only help with table availability.
''';

  static String build(String question, AvailabilityQuery? previous) {
    final now = DateTime.now();
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return 'Current local time: ${days[now.weekday - 1]} ${now.toIso8601String()}\n'
        'Previous request: ${previous == null ? 'none' : jsonEncode(previous.toJson())}\n'
        'Student question: $question';
  }
}
