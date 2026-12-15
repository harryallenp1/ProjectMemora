
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/user.dart';
import '../models/item.dart';

class DatabaseService {
  static final DatabaseService _instance =
      DatabaseService._internal();

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;

    _db = await _initDB();

    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'memora.db');

    return await openDatabase(
      path,
      version: 2,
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
  }

  Future<void> _createFirebaseUidIndex(
    Database db,
  ) async {
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS users_firebase_uid
      ON users (firebaseUid)
    ''');
  }

  // Upgrade the old database without deleting records.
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
  }

  // ==========================================
  // FIREBASE USER
  // ==========================================

  // Call only after successful Firebase authentication.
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

      // Include the Firebase UID in the returned
      // patient profile for caregiver integration.
      return User.fromMap({
        'id': id,
        'username': username,
        'password': '',
        'firebaseUid': firebaseUid,
      });
    });
  }

  // ==========================================
  // LEGACY USER AUTH
  // ==========================================

  // Retained for compatibility with existing modules.
  // Do not use these methods for new Firebase accounts.

  Future<int> registerUser(User user) async {
    final db = await database;

    return await db.insert(
      'users',
      user.toMap(),
    );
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

  // Retrieve existing local patient profiles.
  Future<List<User>> getAllUsers() async {
    final db = await database;

    final result = await db.query('users');

    return result
        .map((map) => User.fromMap(map))
        .toList();
  }

  // ==========================================
  // ITEM CRUD
  // ==========================================

  Future<int> insertItem(Item item) async {
    final db = await database;

    return await db.insert(
      'items',
      item.toMap(),
    );
  }

  Future<List<Item>> getAllItems() async {
    final db = await database;

    final List<Map<String, dynamic>> maps =
        await db.query('items');

    return List.generate(
      maps.length,
      (i) => Item.fromMap(maps[i]),
    );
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

    return result
        .map((map) => Item.fromMap(map))
        .toList();
  }

  Future<int> deleteItem(int id) async {
    final db = await database;

    return await db.delete(
      'items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateItem(Item item) async {
    final db = await database;

    return await db.update(
      'items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }
}
