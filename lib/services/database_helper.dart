import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('expenses.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<String> getDbPath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'expenses.db');
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
    _database = null;
  }

  // --- NEW: Validate Database File ---
  Future<bool> isDatabaseValid(String filePath) async {
    try {
      // Try opening the file as a database in read-only mode
      final db = await openDatabase(filePath, readOnly: true);

      // Try a simple query to ensure tables exist/structure is readable
      await db.query('sqlite_master', limit: 1);

      await db.close();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const doubleType = 'REAL NOT NULL';

    await db.execute('''
      CREATE TABLE expenses (
        id $idType,
        title $textType,
        amount $doubleType,
        date $textType,
        category $textType,
        attachmentPath TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE income (
        id $idType,
        source $textType,
        amount $doubleType
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id $idType,
        name $textType
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE categories (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL
        )
      ''');
    }
  }

  // --- Expenses Methods ---
  Future<void> insertExpense(Map<String, dynamic> row) async {
    final db = await instance.database;
    await db.insert(
      'expenses',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateExpense(Map<String, dynamic> row) async {
    final db = await instance.database;
    await db.update('expenses', row, where: 'id = ?', whereArgs: [row['id']]);
  }

  Future<List<Map<String, dynamic>>> getAllExpenses() async {
    final db = await instance.database;
    return await db.query('expenses', orderBy: 'date DESC');
  }

  Future<void> deleteExpense(String id) async {
    final db = await instance.database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAllExpenses() async {
    final db = await instance.database;
    await db.delete('expenses');
  }

  Future<void> deleteMultipleExpenses(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await instance.database;
    String placeholders = List.filled(ids.length, '?').join(',');
    await db.delete('expenses', where: 'id IN ($placeholders)', whereArgs: ids);
  }

  // --- Income Methods ---
  Future<void> insertIncome(Map<String, dynamic> row) async {
    final db = await instance.database;
    await db.insert(
      'income',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getAllIncome() async {
    final db = await instance.database;
    return await db.query('income');
  }

  Future<void> deleteIncome(String id) async {
    final db = await instance.database;
    await db.delete('income', where: 'id = ?', whereArgs: [id]);
  }

  // --- Category Methods ---
  Future<void> insertCategory(Map<String, dynamic> row) async {
    final db = await instance.database;
    await db.insert(
      'categories',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getAllCategories() async {
    final db = await instance.database;
    return await db.query('categories');
  }

  Future<void> deleteCategory(String id) async {
    final db = await instance.database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
