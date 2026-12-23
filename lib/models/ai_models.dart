/// What the student is asking for, as understood by the AI.
class AvailabilityQuery {
  final bool isAvailabilityQuestion;
  final String? date; // yyyy-MM-dd
  final String? startTime; // HH:mm (24-hour)
  final int? durationMinutes;
  final int? people;
  final String reply; // used for follow-up questions and small talk

  const AvailabilityQuery({
    required this.isAvailabilityQuestion,
    this.date,
    this.startTime,
    this.durationMinutes,
    this.people,
    this.reply = '',
  });

  factory AvailabilityQuery.fromJson(Map<String, dynamic> json) {
    return AvailabilityQuery(
      isAvailabilityQuestion: json['isAvailabilityQuestion'] == true,
      date: json['date'] as String?,
      startTime: json['startTime'] as String?,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt(),
      people: (json['people'] as num?)?.toInt(),
      reply: json['reply'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'startTime': startTime,
        'durationMinutes': durationMinutes,
        'people': people,
      };
}

/// A free table that can be booked from the chat.
class TableMatch {
  final String id;
  final String name;
  final int capacity;
  final DateTime start;
  final DateTime end;
  bool booked = false;

  TableMatch({
    required this.id,
    required this.name,
    required this.capacity,
    required this.start,
    required this.end,
  });
}

class ChatMessage {
  final String text;
  final bool isUser;
  final List<TableMatch> matches;

  const ChatMessage({
    required this.text,
    required this.isUser,
    this.matches = const [],
  });
}
