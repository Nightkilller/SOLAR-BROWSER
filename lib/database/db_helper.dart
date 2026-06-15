import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/history_item.dart';
import '../models/bookmark_item.dart';
import '../models/browser_tab.dart';

class BrowserDatabase {
  static final BrowserDatabase instance = BrowserDatabase._init();
  static Database? _database;

  BrowserDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('solar_browser_v2.db'); // Incremented DB version / file name to avoid migration clashes
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // History Table
    await db.execute('''
      CREATE TABLE history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        url TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        profileId TEXT NOT NULL
      )
    ''');

    // Bookmarks Table
    await db.execute('''
      CREATE TABLE bookmarks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        url TEXT NOT NULL,
        folder TEXT,
        profileId TEXT NOT NULL
      )
    ''');

    // Active Tabs Table (Session Restore per profile)
    await db.execute('''
      CREATE TABLE tabs (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        url TEXT NOT NULL,
        faviconUrl TEXT,
        isIncognito INTEGER NOT NULL,
        isLocked INTEGER NOT NULL,
        profileId TEXT NOT NULL
      )
    ''');

    // Profile Cookies Table
    await db.execute('''
      CREATE TABLE profile_cookies (
        profileId TEXT PRIMARY KEY,
        cookieData TEXT NOT NULL
      )
    ''');

    // Notes Table
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        profileId TEXT NOT NULL
      )
    ''');

    // Profile Settings Table (email, preferences etc.)
    await db.execute('''
      CREATE TABLE profile_settings (
        profileId TEXT NOT NULL,
        key TEXT NOT NULL,
        value TEXT NOT NULL,
        PRIMARY KEY (profileId, key)
      )
    ''');
  }

  // --- HISTORY METHODS ---

  Future<int> insertHistory(HistoryItem item) async {
    final db = await instance.database;
    return await db.insert('history', item.toMap());
  }

  Future<List<HistoryItem>> getHistory({String profileId = 'personal', String? query}) async {
    final db = await instance.database;
    String whereClause = 'profileId = ?';
    List<dynamic> whereArgs = [profileId];

    if (query != null && query.isNotEmpty) {
      whereClause += ' AND (title LIKE ? OR url LIKE ?)';
      whereArgs.addAll(['%$query%', '%$query%']);
    }

    final result = await db.query(
      'history',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'timestamp DESC',
    );

    return result.map((json) => HistoryItem.fromMap(json)).toList();
  }

  Future<int> deleteHistoryItem(int id) async {
    final db = await instance.database;
    return await db.delete(
      'history',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> clearHistory({String profileId = 'personal'}) async {
    final db = await instance.database;
    return await db.delete(
      'history',
      where: 'profileId = ?',
      whereArgs: [profileId],
    );
  }

  // --- BOOKMARK METHODS ---

  Future<int> insertBookmark(BookmarkItem item) async {
    final db = await instance.database;
    final exists = await isBookmarked(item.url, profileId: item.profileId);
    if (exists) return 0;
    return await db.insert('bookmarks', item.toMap());
  }

  Future<List<BookmarkItem>> getBookmarks({String profileId = 'personal', String? query}) async {
    final db = await instance.database;
    String whereClause = 'profileId = ?';
    List<dynamic> whereArgs = [profileId];

    if (query != null && query.isNotEmpty) {
      whereClause += ' AND (title LIKE ? OR url LIKE ?)';
      whereArgs.addAll(['%$query%', '%$query%']);
    }

    final result = await db.query(
      'bookmarks',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'title ASC',
    );

    return result.map((json) => BookmarkItem.fromMap(json)).toList();
  }

  Future<int> deleteBookmarkItem(int id) async {
    final db = await instance.database;
    return await db.delete(
      'bookmarks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteBookmarkByUrl(String url, {String profileId = 'personal'}) async {
    final db = await instance.database;
    return await db.delete(
      'bookmarks',
      where: 'url = ? AND profileId = ?',
      whereArgs: [url, profileId],
    );
  }

  Future<bool> isBookmarked(String url, {String profileId = 'personal'}) async {
    final db = await instance.database;
    final result = await db.query(
      'bookmarks',
      where: 'url = ? AND profileId = ?',
      whereArgs: [url, profileId],
    );
    return result.isNotEmpty;
  }

  // --- TABS METHODS (SESSION RESTORE PER PROFILE) ---

  Future<void> saveTabs(List<BrowserTab> tabs, String profileId) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete(
        'tabs',
        where: 'profileId = ?',
        whereArgs: [profileId],
      );
      for (final tab in tabs) {
        if (!tab.isIncognito) {
          final map = tab.toMap();
          map['profileId'] = profileId;
          await txn.insert('tabs', map);
        }
      }
    });
  }

  Future<List<BrowserTab>> getSavedTabs(String profileId) async {
    final db = await instance.database;
    final result = await db.query(
      'tabs',
      where: 'profileId = ?',
      whereArgs: [profileId],
    );
    return result.map((json) => BrowserTab.fromMap(json)).toList();
  }

  // --- PROFILE COOKIES METHODS ---

  Future<void> saveProfileCookies(String profileId, String cookieJson) async {
    final db = await instance.database;
    await db.insert(
      'profile_cookies',
      {
        'profileId': profileId,
        'cookieData': cookieJson,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getProfileCookies(String profileId) async {
    final db = await instance.database;
    final result = await db.query(
      'profile_cookies',
      where: 'profileId = ?',
      whereArgs: [profileId],
    );
    if (result.isEmpty) return null;
    return result.first['cookieData'] as String?;
  }

  // --- NOTES METHODS ---

  Future<int> insertNote(String title, String content, String profileId) async {
    final db = await instance.database;
    return await db.insert('notes', {
      'title': title,
      'content': content,
      'timestamp': DateTime.now().toIso8601String(),
      'profileId': profileId,
    });
  }

  Future<List<Map<String, dynamic>>> getNotes(String profileId, {String? query}) async {
    final db = await instance.database;
    String whereClause = 'profileId = ?';
    List<dynamic> whereArgs = [profileId];

    if (query != null && query.isNotEmpty) {
      whereClause += ' AND (title LIKE ? OR content LIKE ?)';
      whereArgs.addAll(['%$query%', '%$query%']);
    }

    return await db.query(
      'notes',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'timestamp DESC',
    );
  }

  Future<int> updateNote(int id, String title, String content) async {
    final db = await instance.database;
    return await db.update(
      'notes',
      {
        'title': title,
        'content': content,
        'timestamp': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteNote(int id) async {
    final db = await instance.database;
    return await db.delete(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- PROFILE SETTINGS METHODS ---

  Future<void> _ensureProfileSettingsTable() async {
    final db = await instance.database;
    // Create the table if it doesn't exist (for existing DBs without it)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS profile_settings (
        profileId TEXT NOT NULL,
        key TEXT NOT NULL,
        value TEXT NOT NULL,
        PRIMARY KEY (profileId, key)
      )
    ''');
  }

  Future<void> saveProfileSetting(String profileId, String key, String value) async {
    await _ensureProfileSettingsTable();
    final db = await instance.database;
    await db.insert(
      'profile_settings',
      {
        'profileId': profileId,
        'key': key,
        'value': value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getProfileSetting(String profileId, String key) async {
    await _ensureProfileSettingsTable();
    final db = await instance.database;
    final result = await db.query(
      'profile_settings',
      where: 'profileId = ? AND key = ?',
      whereArgs: [profileId, key],
    );
    if (result.isEmpty) return null;
    return result.first['value'] as String?;
  }

  Future<void> saveProfileEmail(String profileId, String email) async {
    await saveProfileSetting(profileId, 'email', email);
  }

  Future<String?> getProfileEmail(String profileId) async {
    return await getProfileSetting(profileId, 'email');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
    }
  }
}
