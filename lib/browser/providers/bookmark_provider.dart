import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../database/db_helper.dart';
import '../../models/bookmark_item.dart';
import '../../profiles/providers/profile_provider.dart';

class BookmarkNotifier extends StateNotifier<List<BookmarkItem>> {
  final Ref ref;

  BookmarkNotifier(this.ref) : super([]) {
    // Listen for profile switches
    ref.listen<ProfileState>(profileProvider, (previous, next) {
      if (previous?.activeProfile.id != next.activeProfile.id) {
        loadBookmarks();
      }
    });

    loadBookmarks();
  }

  Future<void> loadBookmarks({String? query}) async {
    try {
      final activeProfileId = ref.read(profileProvider).activeProfile.id;
      final bookmarks = await BrowserDatabase.instance.getBookmarks(
        profileId: activeProfileId,
        query: query,
      );
      state = bookmarks;
    } catch (e) {
      state = [];
    }
  }

  Future<bool> addBookmark(String title, String url, {String? folder}) async {
    if (url.isEmpty || url == 'about:blank') return false;
    
    final activeProfileId = ref.read(profileProvider).activeProfile.id;
    final item = BookmarkItem(
      title: title.isEmpty ? url : title,
      url: url,
      folder: folder,
      profileId: activeProfileId,
    );
    try {
      final id = await BrowserDatabase.instance.insertBookmark(item);
      if (id > 0) {
        await loadBookmarks();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> removeBookmark(int id) async {
    try {
      await BrowserDatabase.instance.deleteBookmarkItem(id);
      await loadBookmarks();
    } catch (e) {
      // Error handling
    }
  }

  Future<void> removeBookmarkByUrl(String url) async {
    final activeProfileId = ref.read(profileProvider).activeProfile.id;
    try {
      await BrowserDatabase.instance.deleteBookmarkByUrl(url, profileId: activeProfileId);
      await loadBookmarks();
    } catch (e) {
      // Error handling
    }
  }

  Future<bool> isBookmarked(String url) async {
    final activeProfileId = ref.read(profileProvider).activeProfile.id;
    return await BrowserDatabase.instance.isBookmarked(url, profileId: activeProfileId);
  }
}

final bookmarkProvider = StateNotifierProvider<BookmarkNotifier, List<BookmarkItem>>((ref) {
  return BookmarkNotifier(ref);
});
