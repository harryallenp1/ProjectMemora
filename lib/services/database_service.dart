import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/user.dart';
import '../models/item.dart';

class VoiceRecord {
  final int id;
  final int userId;
  final String transcript;
  final DateTime createdAt;

  const VoiceRecord({
    required this.id,
    required this.userId,
    required this.transcript,
    required this.createdAt,
  });

  factory VoiceRecord.fromMap(Map<String, Object?> map) {
    return VoiceRecord(
      id: map['id'] as int,
      userId: map['userId'] as int,
      transcript: map['transcript'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

class DatabaseService {
  static final DatabaseService _instance =
      DatabaseService._internal();

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  Database? _db;
  Future<Database>? _opening;

  Future<Database> get database async {
    if (_db != null) return _db!;

    final opening = _opening ??= _initDB();

    try {
      _db = await opening;
      return _db!;
    } finally {
      if (identical(_opening, opening)) {
        _opening = null;
      }
    }
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'memora.db');

    return await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(
    Database db,
    int version,
  ) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT,
        password TEXT,
        firebaseUid TEXT
      )
    ''');

    await _createFirebaseUidIndex(db);

    await db.execute('''
      CREATE TABLE items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER,
        name TEXT,
        description TEXT,
        imagePath TEXT,
        location TEXT,
        dateAdded TEXT
      )
    ''');

    await _createVoiceRecordsTable(db);
  }

  Future<void> _createFirebaseUidIndex(
    Database db,
  ) async {
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS users_firebase_uid
      ON users (firebaseUid)
    ''');
  }

  Future<void> _createVoiceRecordsTable(
    Database db,
  ) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS voice_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        transcript TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS voice_records_user_id
      ON voice_records (userId, id)
    ''');
  }

  // Upgrade without deleting existing records.
  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE users ADD COLUMN firebaseUid TEXT',
      );

      await _createFirebaseUidIndex(db);
    }

    if (oldVersion < 3) {
      await _createVoiceRecordsTable(db);
    }
  }

  // FIREBASE AUTHENTICATION

  Future<User> getOrCreateFirebaseUser({
    required String firebaseUid,
    required String username,
  }) async {
    final db = await database;

    return db.transaction((txn) async {
      final existing = await txn.query(
        'users',
        where: 'firebaseUid = ?',
        whereArgs: [firebaseUid],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        return User.fromMap(existing.first);
      }

      final id = await txn.insert('users', {
        'username': username,
        'password': '',
        'firebaseUid': firebaseUid,
      });

      return User.fromMap({
        'id': id,
        'username': username,
        'password': '',
      });
    });
  }

  // LEGACY USER AUTHENTICATION

  Future<int> registerUser(User user) async {
    final db = await database;
    return db.insert('users', user.toMap());
  }

  Future<User?> loginUser(
    String username,
    String password,
  ) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'firebaseUid IS NULL '
          'AND username = ? AND password = ?',
      whereArgs: [username, password],
    );

    return result.isNotEmpty
        ? User.fromMap(result.first)
        : null;
  }

  Future<List<User>> getAllUsers() async {
    final db = await database;
    final result = await db.query('users');

    return result.map(User.fromMap).toList();
  }

  // BELONGINGS CRUD

  Future<int> insertItem(Item item) async {
    final db = await database;

    return db.insert('items', item.toMap());
  }

  Future<List<Item>> getAllItems() async {
    final db = await database;
    final maps = await db.query('items');

    return maps.map(Item.fromMap).toList();
  }

  Future<List<Item>> getItemsByUserId(
    int userId,
  ) async {
    final db = await database;

    final result = await db.query(
      'items',
      where: 'userId = ?',
      whereArgs: [userId],
    );

    return result.map(Item.fromMap).toList();
  }

  Future<int> deleteItem(int id) async {
    final db = await database;

    return db.delete(
      'items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateItem(Item item) async {
    final db = await database;

    return db.update(
      'items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  // VOICE RECORDS

  Future<int> insertVoiceRecord({
    required int userId,
    required String transcript,
  }) async {
    final text = transcript.trim();

    if (text.isEmpty) {
      throw ArgumentError(
        'A voice record cannot be empty.',
      );
    }

    final db = await database;

    return db.insert('voice_records', {
      'userId': userId,
      'transcript': text,
      'createdAt': DateTime.now()
          .toUtc()
          .toIso8601String(),
    });
  }

  Future<List<VoiceRecord>> getVoiceRecordsByUserId(
    int userId,
  ) async {
    final db = await database;

    final rows = await db.query(
      'voice_records',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'id DESC',
    );

    return rows.map(VoiceRecord.fromMap).toList();
  }

  Future<int> deleteVoiceRecord({
    required int userId,
    required int recordId,
  }) async {
    final db = await database;

    return db.delete(
      'voice_records',
      where: 'id = ? AND userId = ?',
      whereArgs: [recordId, userId],
    );
  }
}