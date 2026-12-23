import 'package:flutter/foundation.dart';

import '../models/ai_models.dart';
import '../repositories/ai_repository.dart';

class AiProvider extends ChangeNotifier {
  final AiRepository _repository = AiRepository();
  final List<ChatMessage> _messages = [];
  AvailabilityQuery? _previous;
  bool _isThinking = false;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isThinking => _isThinking;

  Future<void> ask(String question) async {
    final text = question.trim();
    if (text.isEmpty || _isThinking) return;

    _messages.add(ChatMessage(text: text, isUser: true));
    _isThinking = true;
    notifyListeners();

    try {
      _messages.add(await _answer(text));
    } catch (e) {
      debugPrint('Ask AI error: $e');
      _messages.add(
        const ChatMessage(
          text: 'Sorry, I could not check that just now. Please try again.',
          isUser: false,
        ),
      );
    }

    _isThinking = false;
    notifyListeners();
  }

  Future<ChatMessage> _answer(String text) async {
    final query = await _repository.understand(text, _previous);
    if (!query.isAvailabilityQuestion) return _bot(query.reply);
    _previous = query;

    if (query.date == null || query.startTime == null) {
      return _bot(
        query.reply.isEmpty
            ? 'Which date and time would you like?'
            : query.reply,
      );
    }

    final start = DateTime.tryParse('${query.date} ${query.startTime}');
    if (start == null) return _bot('Please tell me the date and time again.');
    if (!start.isAfter(DateTime.now())) {
      return _bot('That time has passed. Please choose a future time.');
    }

    final end = start.add(Duration(minutes: query.durationMinutes ?? 60));
    if (!end.isAfter(start) || end.day != start.day) {
      return _bot('A booking must start and end on the same day.');
    }

    final people = query.people ?? 1;
    final matches = await _repository.findTables(start, end, people);
    final when =
        '${_time(start)} - ${_time(end)} on ${start.day}/${start.month}/${start.year}';

    if (matches.isEmpty) {
      return _bot(
        'No single table for $people is free from $when. Try another time or a smaller group.',
      );
    }

    final best = matches.take(3).toList();
    final names = best.map((t) => t.name).join(', ');
    return ChatMessage(
      text: 'Free for $people from $when: $names. Here are the best matches.',
      isUser: false,
      matches: best,
    );
  }

  ChatMessage _bot(String text) => ChatMessage(
    text: text.isEmpty ? 'I can help you check table availability.' : text,
    isUser: false,
  );

  String _time(DateTime t) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$hour:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  void markBooked(TableMatch match) {
    match.booked = true;
    notifyListeners();
  }
}
