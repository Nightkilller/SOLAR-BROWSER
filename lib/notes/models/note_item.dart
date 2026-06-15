import 'package:intl/intl.dart';

class NoteItem {
  final int? id;
  final String title;
  final String content;
  final DateTime timestamp;
  final String profileId;

  NoteItem({
    this.id,
    required this.title,
    required this.content,
    required this.timestamp,
    required this.profileId,
  });

  String get formattedDate {
    return DateFormat('MMM dd, yyyy • hh:mm a').format(timestamp);
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
      'profileId': profileId,
    };
  }

  factory NoteItem.fromMap(Map<String, dynamic> map) {
    return NoteItem(
      id: map['id'] as int?,
      title: map['title'] as String,
      content: map['content'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      profileId: map['profileId'] as String,
    );
  }
}
