import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

/// DatabaseHelper menyediakan implementasi SQLite (SQFLite)
/// untuk penyimpanan data lokal secara terstruktur (offline cache/history).
class DatabaseHelper {
  static const String _dbName = 'arrava_local.db';
  static const int _dbVersion = 1;

  // Nama tabel
  static const String tableQuizHistory = 'quiz_history';
  static const String tableOfflineCache = 'offline_cache';

  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Tabel riwayat pengerjaan kuis lokal
    await db.execute('''
      CREATE TABLE $tableQuizHistory (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        quiz_id INTEGER NOT NULL,
        quiz_title TEXT,
        score INTEGER NOT NULL,
        total_questions INTEGER NOT NULL,
        completed_at TEXT NOT NULL
      )
    ''');

    // 2. Tabel cache data modul / konten offline
    await db.execute('''
      CREATE TABLE $tableOfflineCache (
        key TEXT PRIMARY KEY,
        json_data TEXT NOT NULL,
        cached_at TEXT NOT NULL
      )
    ''');
  }

  // --- CRUD Operasi untuk Riwayat Kuis ---

  /// Menyimpan riwayat pengerjaan kuis ke SQLite (Create)
  Future<int> insertQuizHistory({
    required int quizId,
    required String quizTitle,
    required int score,
    required int totalQuestions,
  }) async {
    final db = await database;
    return await db.insert(
      tableQuizHistory,
      {
        'quiz_id': quizId,
        'quiz_title': quizTitle,
        'score': score,
        'total_questions': totalQuestions,
        'completed_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Mengambil semua riwayat pengerjaan kuis (Read)
  Future<List<Map<String, dynamic>>> getQuizHistories() async {
    final db = await database;
    return await db.query(
      tableQuizHistory,
      orderBy: 'completed_at DESC',
    );
  }

  /// Menghapus satu data riwayat kuis (Delete)
  Future<int> deleteQuizHistory(int id) async {
    final db = await database;
    return await db.delete(
      tableQuizHistory,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Menghapus seluruh riwayat kuis
  Future<int> clearAllQuizHistories() async {
    final db = await database;
    return await db.delete(tableQuizHistory);
  }

  // --- CRUD Operasi untuk Offline Cache Key-Value ---

  /// Simpan atau perbarui cache JSON data (Create / Update)
  Future<void> saveCache(String key, String jsonData) async {
    final db = await database;
    await db.insert(
      tableOfflineCache,
      {
        'key': key,
        'json_data': jsonData,
        'cached_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Ambil cache JSON data berdasarkan key (Read)
  Future<String?> getCache(String key) async {
    final db = await database;
    final results = await db.query(
      tableOfflineCache,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (results.isNotEmpty) {
      return results.first['json_data'] as String?;
    }
    return null;
  }
}
