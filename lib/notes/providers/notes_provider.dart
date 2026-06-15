import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../database/db_helper.dart';
import '../models/note_item.dart';
import '../../profiles/providers/profile_provider.dart';

class NotesNotifier extends StateNotifier<List<NoteItem>> {
  final Ref ref;

  NotesNotifier(this.ref) : super([]) {
    // Listen for profile switches to reload notes
    ref.listen<ProfileState>(profileProvider, (previous, next) {
      if (previous?.activeProfile.id != next.activeProfile.id) {
        loadNotes();
      }
    });

    loadNotes();
  }

  Future<void> loadNotes({String? query}) async {
    try {
      final activeProfileId = ref.read(profileProvider).activeProfile.id;
      final rawNotes = await BrowserDatabase.instance.getNotes(
        activeProfileId,
        query: query,
      );
      state = rawNotes.map((json) => NoteItem.fromMap(json)).toList();
    } catch (e) {
      state = [];
    }
  }

  Future<int> addNote(String title, String content) async {
    final activeProfileId = ref.read(profileProvider).activeProfile.id;
    try {
      final id = await BrowserDatabase.instance.insertNote(
        title.isEmpty ? 'Untitled Note' : title,
        content,
        activeProfileId,
      );
      await loadNotes();
      return id;
    } catch (e) {
      return 0;
    }
  }

  Future<void> updateNote(int id, String title, String content) async {
    try {
      await BrowserDatabase.instance.updateNote(id, title, content);
      await loadNotes();
    } catch (e) {
      // Error handling
    }
  }

  Future<void> deleteNote(int id) async {
    try {
      await BrowserDatabase.instance.deleteNote(id);
      await loadNotes();
    } catch (e) {
      // Error handling
    }
  }
}

final notesProvider = StateNotifierProvider<NotesNotifier, List<NoteItem>>((ref) {
  return NotesNotifier(ref);
});
