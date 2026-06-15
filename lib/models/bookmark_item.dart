class BookmarkItem {
  final int? id;
  final String title;
  final String url;
  final String? folder;
  final String profileId;

  BookmarkItem({
    this.id,
    required this.title,
    required this.url,
    this.folder,
    this.profileId = 'personal',
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'url': url,
      'folder': folder,
      'profileId': profileId,
    };
  }

  factory BookmarkItem.fromMap(Map<String, dynamic> map) {
    return BookmarkItem(
      id: map['id'] as int?,
      title: map['title'] as String,
      url: map['url'] as String,
      folder: map['folder'] as String?,
      profileId: map['profileId'] as String? ?? 'personal',
    );
  }
}
