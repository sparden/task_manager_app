import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/task_model.dart';

class DatabaseService {
  static Database? _database;
  static const String tableName = 'tasks';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'task_manager.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add new columns for version 2
      await db.execute('ALTER TABLE $tableName ADD COLUMN description TEXT');
      await db.execute('ALTER TABLE $tableName ADD COLUMN createdAt INTEGER');
      await db.execute('ALTER TABLE $tableName ADD COLUMN updatedAt INTEGER');

      // Set default values for existing rows
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.execute('UPDATE $tableName SET createdAt = $now, updatedAt = $now WHERE createdAt IS NULL');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableName (
        localId TEXT PRIMARY KEY,
        id INTEGER,
        userId INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        completed INTEGER NOT NULL DEFAULT 0,
        syncStatus INTEGER NOT NULL DEFAULT 0,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL
      )
    ''');
  }

  Future<List<Task>> getAllTasks() async {
    final db = await database;
    final maps = await db.query(
      tableName,
      where: 'syncStatus != ?',
      whereArgs: [SyncStatus.pendingDelete.index],
    );
    return maps.map((map) => Task.fromDatabase(map)).toList();
  }

  Future<List<Task>> getPendingTasks() async {
    final db = await database;
    final maps = await db.query(
      tableName,
      where: 'syncStatus != ?',
      whereArgs: [SyncStatus.synced.index],
    );
    return maps.map((map) => Task.fromDatabase(map)).toList();
  }

  Future<Task?> getTaskByLocalId(String localId) async {
    final db = await database;
    final maps = await db.query(
      tableName,
      where: 'localId = ?',
      whereArgs: [localId],
    );
    if (maps.isEmpty) return null;
    return Task.fromDatabase(maps.first);
  }

  Future<void> insertTask(Task task) async {
    final db = await database;
    await db.insert(
      tableName,
      task.toDatabase(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertTasks(List<Task> tasks) async {
    final db = await database;
    final batch = db.batch();
    for (final task in tasks) {
      batch.insert(
        tableName,
        task.toDatabase(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> updateTask(Task task) async {
    final db = await database;
    await db.update(
      tableName,
      task.toDatabase(),
      where: 'localId = ?',
      whereArgs: [task.localId],
    );
  }

  Future<void> deleteTask(String localId) async {
    final db = await database;
    await db.delete(
      tableName,
      where: 'localId = ?',
      whereArgs: [localId],
    );
  }

  Future<void> clearAllTasks() async {
    final db = await database;
    await db.delete(tableName);
  }

  Future<void> markTaskForDeletion(String localId) async {
    final db = await database;
    await db.update(
      tableName,
      {'syncStatus': SyncStatus.pendingDelete.index},
      where: 'localId = ?',
      whereArgs: [localId],
    );
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
