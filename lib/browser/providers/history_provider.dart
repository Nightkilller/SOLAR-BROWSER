import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../database/db_helper.dart';
import '../../models/history_item.dart';
import '../../profiles/providers/profile_provider.dart';

class HistoryNotifier extends StateNotifier<List<HistoryItem>> {
  final Ref ref;

  HistoryNotifier(this.ref) : super([]) {
    // Listen for profile switches
    ref.listen<ProfileState>(profileProvider, (previous, next) {
      if (previous?.activeProfile.id != next.activeProfile.id) {
        loadHistory();
      }
    });

    loadHistory();
  }

  Future<void> loadHistory({String? query}) async {
    try {
      final activeProfileId = ref.read(profileProvider).activeProfile.id;
      final history = await BrowserDatabase.instance.getHistory(
        profileId: activeProfileId,
        query: query,
      );
      state = history;
    } catch (e) {
      state = [];
    }
  }

  Future<void> addHistory(String title, String url) async {
    if (url == 'about:blank' || url.startsWith('solar://') || url.isEmpty) return;
    
    final activeProfileId = ref.read(profileProvider).activeProfile.id;
    final item = HistoryItem(
      title: title.isEmpty ? url : title,
      url: url,
      timestamp: DateTime.now(),
      profileId: activeProfileId,
    );
    try {
      await BrowserDatabase.instance.insertHistory(item);
      await loadHistory();
    } catch (e) {
      // Error handling
    }
  }

  Future<void> deleteItem(int id) async {
    try {
      await BrowserDatabase.instance.deleteHistoryItem(id);
      await loadHistory();
    } catch (e) {
      // Error handling
    }
  }

  Future<void> clearAll() async {
    final activeProfileId = ref.read(profileProvider).activeProfile.id;
    try {
      await BrowserDatabase.instance.clearHistory(profileId: activeProfileId);
      state = [];
    } catch (e) {
      // Error handling
    }
  }
}

final historyProvider = StateNotifierProvider<HistoryNotifier, List<HistoryItem>>((ref) {
  return HistoryNotifier(ref);
});
