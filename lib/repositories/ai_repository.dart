import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';

import '../models/ai_models.dart';
import '../services/prompt_builder.dart';
import 'booking_repository.dart';

class AiRepository {
  final BookingRepository _bookings = BookingRepository();

  late final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-4-hydrogen',
    systemInstruction: Content.system(PromptBuilder.systemInstruction),
    generationConfig: GenerationConfig(
      responseMimeType: 'application/json',
      responseSchema: Schema.object(
        properties: {
          'isAvailabilityQuestion': Schema.boolean(),
          'date': Schema.string(nullable: true),
          'startTime': Schema.string(nullable: true),
          'durationMinutes': Schema.integer(nullable: true),
          'people': Schema.integer(nullable: true),
          'reply': Schema.string(),
        },
      ),
    ),
  );

  /// Step 1: the AI turns plain language into structured data.
  Future<AvailabilityQuery> understand(
    String question,
    AvailabilityQuery? previous,
  ) async {
    final response = await _model
        .generateContent([
          Content.text(PromptBuilder.build(question, previous)),
        ])
        .timeout(const Duration(seconds: 30));
    return AvailabilityQuery.fromJson(
      jsonDecode(response.text ?? '{}') as Map<String, dynamic>,
    );
  }

  /// Step 2: the app checks real Firestore data.
  Future<List<TableMatch>> findTables(
    DateTime start,
    DateTime end,
    int people,
  ) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('spaces')
        .get();

    final candidates = snapshot.docs
        .where((doc) {
          final data = doc.data();
          final capacity = (data['capacity'] as num?)?.toInt() ?? 4;
          return (data['type'] ?? 'Table') == 'Table' &&
              data['status'] != 'Maintenance' &&
              capacity >= people;
        })
        .map((doc) {
          return TableMatch(
            id: doc.id,
            name: doc.data()['name'] as String? ?? doc.id,
            capacity: (doc.data()['capacity'] as num?)?.toInt() ?? 4,
            start: start,
            end: end,
          );
        })
        .toList();

    final free = await Future.wait(
      candidates.map(
        (t) => _bookings.checkAvailability(
          spaceId: t.id,
          startTime: start,
          endTime: end,
        ),
      ),
    );

    final matches = [
      for (var i = 0; i < candidates.length; i++)
        if (free[i]) candidates[i],
    ];
    // Smallest suitable table first.
    matches.sort((a, b) {
      final bySize = a.capacity.compareTo(b.capacity);
      return bySize != 0 ? bySize : a.id.compareTo(b.id);
    });
    return matches;
  }
}
