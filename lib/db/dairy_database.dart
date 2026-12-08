import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DairyDatabase {
  static final DairyDatabase instance = DairyDatabase._init();
  static Database? _database;

  static const String farmId = 'friends_modern_dairy';

  DairyDatabase._init();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _farmDoc =>
      _firestore.collection('farms').doc(farmId);

  CollectionReference<Map<String, dynamic>> _col(String name) =>
      _farmDoc.collection(name);

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('friends_modern_dairy_v4.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE animals (
        tag_id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        breed TEXT NOT NULL,
        category TEXT NOT NULL,
        dob TEXT NOT NULL,
        sire_id TEXT,
        dam_id TEXT,
        status TEXT NOT NULL,
        lactation_no INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE milk_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        shift TEXT NOT NULL,
        tag_id TEXT NOT NULL,
        liters REAL NOT NULL,
        fat REAL,
        snf REAL,
        saleable INTEGER NOT NULL DEFAULT 1,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE feed_ration (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        group_or_tag TEXT NOT NULL,
        green_fodder_kg REAL DEFAULT 0,
        dry_fodder_kg REAL DEFAULT 0,
        concentrate_kg REAL DEFAULT 0,
        mineral_gm REAL DEFAULT 0,
        supplement TEXT,
        cost_inr REAL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE breeding_ai (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tag_id TEXT NOT NULL,
        heat_date TEXT,
        ai_date TEXT NOT NULL,
        bull_straw_id TEXT NOT NULL,
        technician TEXT,
        heat_check_21d TEXT NOT NULL,
        pd_check_60d TEXT NOT NULL,
        pd_result TEXT DEFAULT 'Pending',
        dry_off_220d TEXT NOT NULL,
        expected_calving_280d TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE calving_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mother_tag_id TEXT NOT NULL,
        calving_date TEXT NOT NULL,
        calf_tag_id TEXT NOT NULL,
        calf_gender TEXT NOT NULL,
        birth_weight_kg REAL,
        calving_ease TEXT,
        colostrum_fed INTEGER DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE medicine_treatment (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        tag_id TEXT NOT NULL,
        symptoms TEXT NOT NULL,
        diagnosis TEXT NOT NULL,
        medicine_name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        cost_inr REAL DEFAULT 0,
        withdrawal_days INTEGER NOT NULL DEFAULT 0,
        safe_milk_date TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE vaccination_deworming (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date_given TEXT NOT NULL,
        tag_or_batch TEXT NOT NULL,
        type TEXT NOT NULL,
        product_name TEXT NOT NULL,
        batch_no TEXT,
        cost_inr REAL DEFAULT 0,
        interval_days INTEGER NOT NULL,
        next_due_date TEXT NOT NULL
      )
    ''');

    await db.insert('settings', {'key': 'milk_rate_inr', 'value': '55.0'});

    await db.insert('animals', {
      'tag_id': 'HF-001',
      'name': 'Rani',
      'breed': 'Holstein Friesian',
      'category': 'Cow',
      'dob': '2022-04-10',
      'sire_id': 'HF-BULL-12',
      'dam_id': 'HF-000',
      'status': 'Milking',
      'lactation_no': 2
    });
    await db.insert('animals', {
      'tag_id': 'HF-002',
      'name': 'Noor',
      'breed': 'HF Crossbreed',
      'category': 'Cow',
      'dob': '2021-08-15',
      'sire_id': 'HF-BULL-08',
      'dam_id': 'HF-000',
      'status': 'Pregnant',
      'lactation_no': 3
    });
  }

  // --- Cloud Sync & Activity Helpers ---

  Future<void> _logActivity(String summary, {String updatedBy = 'Partner'}) async {
    try {
      await _col('activity_feed').add({
        'summary': summary,
        'updated_by': updatedBy,
        'created_at': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Queued automatically by Firestore offline persistence
    }
  }

  Future<void> pushRowToCloud(
    String table,
    String docId,
    Map<String, dynamic> data, {
    String? summary,
    String updatedBy = 'Partner',
  }) async {
    try {
      final payload = Map<String, dynamic>.from(data)
        ..['updated_at'] = FieldValue.serverTimestamp()
        ..['updated_by'] = updatedBy;
      await _col(table).doc(docId).set(payload, SetOptions(merge: true));
      if (summary != null) {
        await _logActivity(summary, updatedBy: updatedBy);
      }
    } catch (_) {}
  }

  Future<void> deleteRowFromCloud(
    String table,
    String docId, {
    String? summary,
    String updatedBy = 'Partner',
  }) async {
    try {
      await _col(table).doc(docId).delete();
      if (summary != null) {
        await _logActivity(summary, updatedBy: updatedBy);
      }
    } catch (_) {}
  }

  /// Pulls latest cloud records into local SQLite for fast offline reads
  Future<void> syncAllFromCloud() async {
    final db = await database;
    try {
      final settingsSnap = await _col('settings').get();
      for (final doc in settingsSnap.docs) {
        final d = doc.data();
        if (d['value'] != null) {
          await db.insert(
            'settings',
            {'key': doc.id, 'value': d['value'].toString()},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      final animalsSnap = await _col('animals').get();
      for (final doc in animalsSnap.docs) {
        final d = Map<String, dynamic>.from(doc.data())
          ..remove('updated_at')
          ..remove('updated_by');
        d['tag_id'] ??= doc.id;
        await db.insert('animals', d, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      const idTables = [
        'milk_log',
        'feed_ration',
        'breeding_ai',
        'calving_log',
        'medicine_treatment',
        'vaccination_deworming',
      ];
      for (final table in idTables) {
        final snap = await _col(table).get();
        for (final doc in snap.docs) {
          final d = Map<String, dynamic>.from(doc.data())
            ..remove('updated_at')
            ..remove('updated_by');
          final parsedId = int.tryParse(doc.id);
          if (parsedId != null) {
            d['id'] = parsedId;
          }
          await db.insert(table, d, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    } catch (_) {}
  }

  /// Real-time stream of latest farm activity updates across all 4 devices
  Stream<QuerySnapshot<Map<String, dynamic>>> watchActivityFeed({int limit = 20}) {
    return _col('activity_feed')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots();
  }

  /// Real-time stream for any table collection
  Stream<QuerySnapshot<Map<String, dynamic>>> watchTable(String table) {
    return _col(table).snapshots();
  }

  // --- Existing & Sync-Enabled Queries ---

  Future<double> getMilkRate() async {
    final db = await database;
    final res = await db.query('settings', where: 'key = ?', whereArgs: ['milk_rate_inr']);
    if (res.isEmpty) return 55.0;
    return double.tryParse(res.first['value'].toString()) ?? 55.0;
  }

  Future<void> setMilkRate(double rate, {String updatedBy = 'Partner'}) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': 'milk_rate_inr', 'value': rate.toString()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await pushRowToCloud(
      'settings',
      'milk_rate_inr',
      {'key': 'milk_rate_inr', 'value': rate.toString()},
      summary: 'Updated milk rate to ₹${rate.toStringAsFixed(2)}/L',
      updatedBy: updatedBy,
    );
  }

  Future<bool> hasActiveWithdrawal(String tagId, String onDate) async {
    final db = await database;
    final res = await db.query(
      'medicine_treatment',
      where: 'tag_id = ? AND safe_milk_date > ?',
      whereArgs: [tagId, onDate],
    );
    return res.isNotEmpty;
  }

  Future<Map<String, dynamic>?> getAnimalFullRecord(String tagId) async {
    final db = await database;
    final animals = await db.query('animals', where: 'tag_id = ?', whereArgs: [tagId]);
    if (animals.isEmpty) return null;

    final milk = await db.query('milk_log', where: 'tag_id = ?', whereArgs: [tagId], orderBy: 'id DESC', limit: 5);
    final ai = await db.query('breeding_ai', where: 'tag_id = ?', whereArgs: [tagId], orderBy: 'id DESC', limit: 3);
    final meds = await db.query('medicine_treatment', where: 'tag_id = ?', whereArgs: [tagId], orderBy: 'id DESC', limit: 5);

    return {
      'animal': animals.first,
      'milk': milk,
      'ai': ai,
      'meds': meds,
    };
  }

  Future<Map<String, dynamic>> getDashboardSummary() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final nextWeek = DateTime.now().add(const Duration(days: 7)).toIso8601String().substring(0, 10);

    final animals = await db.rawQuery("SELECT COUNT(*) as cnt FROM animals WHERE status != 'Sold'");
    final milking = await db.rawQuery("SELECT COUNT(*) as cnt FROM animals WHERE status = 'Milking'");
    final todayMilk = await db.rawQuery("SELECT COALESCE(SUM(liters), 0) as total FROM milk_log WHERE date = ?", [today]);
    final withdrawals = await db.query('medicine_treatment', where: 'safe_milk_date > ?', whereArgs: [today]);
    final dueVac = await db.query('vaccination_deworming', where: 'next_due_date <= ?', whereArgs: [nextWeek]);
    final upcomingCalving = await db.query('breeding_ai', where: "pd_result = 'Positive' AND expected_calving_280d >= ?", whereArgs: [today], orderBy: 'expected_calving_280d ASC', limit: 5);

    return {
      'total_animals': animals.first['cnt'],
      'milking_cows': milking.first['cnt'],
      'today_milk': todayMilk.first['total'],
      'withdrawals': withdrawals,
      'due_vac': dueVac,
      'upcoming_calving': upcomingCalving,
    };
  }

  /// Calculates P&L metrics for a given start date (YYYY-MM-DD)
  Future<Map<String, dynamic>> getProfitLossReport(String fromDate) async {
    final db = await database;
    final rate = await getMilkRate();

    final totalMilkRes = await db.rawQuery("SELECT COALESCE(SUM(liters), 0) as total FROM milk_log WHERE date >= ?", [fromDate]);
    final saleableMilkRes = await db.rawQuery("SELECT COALESCE(SUM(liters), 0) as total FROM milk_log WHERE date >= ? AND saleable = 1", [fromDate]);
    final discardedMilkRes = await db.rawQuery("SELECT COALESCE(SUM(liters), 0) as total FROM milk_log WHERE date >= ? AND saleable = 0", [fromDate]);

    final feedCostRes = await db.rawQuery("SELECT COALESCE(SUM(cost_inr), 0) as total FROM feed_ration WHERE date >= ?", [fromDate]);
    final medCostRes = await db.rawQuery("SELECT COALESCE(SUM(cost_inr), 0) as total FROM medicine_treatment WHERE date >= ?", [fromDate]);
    final vacCostRes = await db.rawQuery("SELECT COALESCE(SUM(cost_inr), 0) as total FROM vaccination_deworming WHERE date_given >= ?", [fromDate]);

    final dailyBreakdown = await db.rawQuery('''
      SELECT m.date,
             COALESCE(SUM(CASE WHEN m.saleable = 1 THEN m.liters ELSE 0 END), 0) as saleable_liters,
             COALESCE((SELECT SUM(cost_inr) FROM feed_ration f WHERE f.date = m.date), 0) as feed_cost
      FROM milk_log m
      WHERE m.date >= ?
      GROUP BY m.date
      ORDER BY m.date DESC
      LIMIT 15
    ''', [fromDate]);

    final double totalMilk = (totalMilkRes.first['total'] as num).toDouble();
    final double saleableMilk = (saleableMilkRes.first['total'] as num).toDouble();
    final double discardedMilk = (discardedMilkRes.first['total'] as num).toDouble();
    final double feedCost = (feedCostRes.first['total'] as num).toDouble();
    final double medCost = (medCostRes.first['total'] as num).toDouble() + (vacCostRes.first['total'] as num).toDouble();

    final double revenue = saleableMilk * rate;
    final double totalExpense = feedCost + medCost;
    final double netProfit = revenue - totalExpense;
    final double costPerLiter = totalMilk > 0 ? totalExpense / totalMilk : 0.0;

    return {
      'rate': rate,
      'total_milk': totalMilk,
      'saleable_milk': saleableMilk,
      'discarded_milk': discardedMilk,
      'revenue': revenue,
      'feed_cost': feedCost,
      'med_cost': medCost,
      'total_expense': totalExpense,
      'net_profit': netProfit,
      'cost_per_liter': costPerLiter,
      'daily_breakdown': dailyBreakdown,
    };
  }
}
