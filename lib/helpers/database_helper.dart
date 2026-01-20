
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../models/customer.dart';
import 'db_config/db_config.dart' as db_config;

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    
    // Config factory for Web/Desktop
    if (kIsWeb || (defaultTargetPlatform == TargetPlatform.linux || 
                   defaultTargetPlatform == TargetPlatform.windows || 
                   defaultTargetPlatform == TargetPlatform.macOS)) {
      try {
        var factory = await db_config.getDatabaseFactory();
        databaseFactory = factory;
      } catch (e) {
        // Fallback or ignore for mobile if it returns null/error
        print("Database factory init error: $e");
      }
    }

    _database = await _initDB('customers.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path, 
      version: 3, 
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE customers ADD COLUMN status TEXT');
      await db.execute("UPDATE customers SET status = 'Pending' WHERE status IS NULL");
      await db.execute('ALTER TABLE customers ADD COLUMN service_notes TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE customers ADD COLUMN custom_id TEXT');
    }
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const textTypeNullable = 'TEXT';

    await db.execute('''
    CREATE TABLE customers (
      id $idType,
      custom_id $textTypeNullable,
      name $textType,
      address $textType,
      item_sold $textType,
      sale_date $textType,
      service_date $textType,
      next_service_date $textType,
      complain_history $textTypeNullable,
      instrument_history $textTypeNullable,
      status $textTypeNullable,
      service_notes $textTypeNullable
    )
    ''');
  }

  Future<int> create(Customer customer) async {
    final db = await instance.database;
    return await db.insert('customers', customer.toMap());
  }

  Future<Customer> readCustomer(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'customers',
      columns: null, // all columns
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Customer.fromMap(maps.first);
    } else {
      throw Exception('ID $id not found');
    }
  }

  Future<List<Customer>> readAllCustomers() async {
    final db = await instance.database;
    final result = await db.query('customers', orderBy: 'id DESC'); // Latest first
    return result.map((json) => Customer.fromMap(json)).toList();
  }

  Future<List<Customer>> searchCustomers(String query, {int limit = 20, int offset = 0}) async {
    final db = await instance.database;
    final result = await db.query(
      'customers',
      where: 'name LIKE ? OR address LIKE ? OR item_sold LIKE ? OR sale_date LIKE ? OR next_service_date LIKE ? OR custom_id LIKE ?',
      whereArgs: ['%$query%', '%$query%', '%$query%', '%$query%', '%$query%', '%$query%'],
      limit: limit,
      offset: offset,
      orderBy: 'id DESC',
    );
    return result.map((json) => Customer.fromMap(json)).toList();
  }
  
  // Method for Service Schedule (Exact date or Range)
  // dateStr in YYYY-MM-DD format
  Future<List<Customer>> getServicesForDate(String dateStr, {int limit = 20, int offset = 0}) async {
    final db = await instance.database;
    // We assume next_service_date is stored as ISO8601 (YYYY-MM-DD...)
    // So we match the start
    final result = await db.query(
      'customers',
      where: 'next_service_date LIKE ?',
      whereArgs: ['$dateStr%'],
      limit: limit,
      offset: offset,
      orderBy: 'next_service_date ASC', // Earliest service first
    );
    return result.map((json) => Customer.fromMap(json)).toList();
  }

  Future<List<Customer>> getServicesForRange(String startDate, String endDate, {int limit = 20, int offset = 0}) async {
    final db = await instance.database;
    final result = await db.query(
      'customers',
      where: 'next_service_date >= ? AND next_service_date <= ?',
      whereArgs: [startDate, endDate],
      limit: limit,
      offset: offset,
      orderBy: 'next_service_date ASC',
    );
    return result.map((json) => Customer.fromMap(json)).toList();
  }


  // History Tab: Recent services with optional date filter
  Future<List<Customer>> getServiceHistory({String? startDate, String? endDate, String? status = 'Completed', String? query, int limit = 50}) async {
    final db = await instance.database;
    String? where;
    List<Object?> whereArgs = [];

    List<String> conditions = [];
    if (startDate != null && endDate != null) {
      conditions.add('service_date >= ? AND service_date <= ?');
      whereArgs.add(startDate);
      whereArgs.add(endDate);
    }
    
    if (status != null) {
      conditions.add('status = ?');
      whereArgs.add(status);
    }
    
    if (query != null && query.isNotEmpty) {
      conditions.add('name LIKE ?');
      whereArgs.add('%$query%');
    }

    if (conditions.isNotEmpty) {
      where = conditions.join(' AND ');
    }
    // whereArgs is already populated

    final result = await db.query(
      'customers',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'service_date DESC',
      limit: limit,
    );
    return result.map((json) => Customer.fromMap(json)).toList();
  }

  // Statistics for Dashboard
  Future<Map<String, int>> getDashboardStats() async {
    final db = await instance.database;
    final now = DateTime.now();
    final today = DateFormat('yyyy-MM-dd').format(now);
    
    // Calculate start dates
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfMonth = DateTime(now.year, now.month, 1);
    
    final fmt = DateFormat('yyyy-MM-dd');
    final sWeek = fmt.format(startOfWeek);
    final sMonth = fmt.format(startOfMonth);

    // Helpers
    Future<int> count(String where, List<Object?> args) async {
      return Sqflite.firstIntValue(await db.query('customers', columns: ['COUNT(*)'], where: where, whereArgs: args)) ?? 0;
    }

    return {
      'total_customers': await count('1=1', []),
      
      // Done (service_date)
      'done_today': await count('service_date = ?', [today]),
      'done_week': await count('service_date >= ?', [sWeek]), // Assuming future dates aren't in service_date
      'done_month': await count('service_date >= ?', [sMonth]),

      // Pending (next_service_date)
      'pending_today': await count('next_service_date = ?', [today]),
      'pending_week': await count('next_service_date >= ? AND next_service_date <= ?', [sWeek, fmt.format(startOfWeek.add(const Duration(days: 6)))]),
      'pending_month': await count('next_service_date >= ? AND next_service_date <= ?', [sMonth, fmt.format(DateTime(now.year, now.month + 1, 0))]),
    };
  }

  Future<int> update(Customer customer) async {
    final db = await instance.database;
    return db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await instance.database;
    return await db.delete(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
