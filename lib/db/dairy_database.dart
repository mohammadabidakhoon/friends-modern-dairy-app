import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DairyDatabase {
  static final DairyDatabase instance = DairyDatabase._init();
  static Database? _database;

  DairyDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('friends_modern_dairy_v2.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createFeedTable(db);
        }
      },
    );
  }

  Future<void> _createFeedTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS feed_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        brand_name TEXT NOT NULL,
        feed_grade TEXT NOT NULL,
        feed_type TEXT NOT NULL,
        package_size TEXT NOT NULL,
        quantity_kg REAL NOT NULL,
        cost_inr REAL NOT NULL,
        notes TEXT
      )
    ''');
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE animals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tag_id TEXT UNIQUE NOT NULL,
        name TEXT NOT NULL,
        breed TEXT NOT NULL,
        category TEXT NOT NULL,
        dob TEXT,
        status TEXT NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE milk_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        shift TEXT NOT NULL,
        tag_id TEXT NOT NULL,
        liters REAL NOT NULL,
        fat_percent REAL,
        rate_per_liter REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE health_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        tag_id TEXT NOT NULL,
        record_type TEXT NOT NULL,
        medicine_name TEXT NOT NULL,
        dosage TEXT,
        vet_name TEXT NOT NULL,
        next_due_date TEXT,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        amount REAL NOT NULL
      )
    ''');

    await _createFeedTable(db);
  }

  // --- ANIMALS ---
  Future<int> insertAnimal(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('animals', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List>> getAnimals() async {
    final db = await instance.database;
    return await db.query('animals', orderBy: 'id DESC');
  }

  Future?> getAnimalByTag(String tagId) async {
    final db = await instance.database;
    final res = await db.query('animals', where: 'tag_id = ?', whereArgs: [tagId]);
    return res.isNotEmpty ? res.first : null;
  }

  Future<int> deleteAnimal(int id) async {
    final db = await instance.database;
    return await db.delete('animals', where: 'id = ?', whereArgs: [id]);
  }

  // --- MILK LOGS ---
  Future<int> insertMilkLog(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('milk_logs', row);
  }

  Future<List>> getMilkLogs() async {
    final db = await instance.database;
    return await db.query('milk_logs', orderBy: 'date DESC, id DESC');
  }

  // --- HEALTH & MEDICATION ---
  Future<int> insertHealthLog(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('health_logs', row);
  }

  Future<List>> getHealthLogs() async {
    final db = await instance.database;
    return await db.query('health_logs', orderBy: 'date DESC, id DESC');
  }

  // --- FEEDING RECORDS ---
  Future<int> insertFeedLog(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('feed_logs', row);
  }

  Future<List>> getFeedLogs() async {
    final db = await instance.database;
    return await db.query('feed_logs', orderBy: 'date DESC, id DESC');
  }

  Future<int> deleteFeedLog(int id) async {
    final db = await instance.database;
    return await db.delete('feed_logs', where: 'id = ?', whereArgs: [id]);
  }

  // --- P&L TRANSACTIONS ---
  Future<int> insertTransaction(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('transactions', row);
  }

  Future<List>> getTransactions() async {
    final db = await instance.database;
    return await db.query('transactions', orderBy: 'date DESC, id DESC');
  }
}
