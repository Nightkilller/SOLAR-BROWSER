class HistoryItem {
  final int? id;
  final String title;
  final String url;
  final DateTime timestamp;
  final String profileId;

  HistoryItem({
    this.id,
    required this.title,
    required this.url,
    required this.timestamp,
    this.profileId = 'personal',
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'url': url,
      'timestamp': timestamp.toIso8601String(),
      'profileId': profileId,
    };
  }

  factory HistoryItem.fromMap(Map<String, dynamic> map) {
    return HistoryItem(
      id: map['id'] as int?,
      title: map['title'] as String,
      url: map['url'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      profileId: map['profileId'] as String? ?? 'personal',
    );
  }
}
