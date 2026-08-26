import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/product.dart';
import '../models/party.dart';
import '../models/app_transaction.dart';
import '../models/staff.dart';
import '../models/note.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('nazah_ledger.db');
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

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE staff (
        id TEXT PRIMARY KEY,
        name TEXT,
        role TEXT,
        phone TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        title TEXT,
        content TEXT,
        date TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        code TEXT,
        name TEXT,
        description TEXT,
        price REAL,
        stock_quantity INTEGER,
        image_base64 TEXT,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE parties (
        id TEXT PRIMARY KEY,
        name TEXT,
        phone TEXT,
        type TEXT,
        balance REAL,
        address TEXT,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        party_id TEXT,
        type TEXT,
        amount REAL,
        note TEXT,
        date TEXT,
        created_at TEXT
      )
    ''');
  }

  // --- CRUD for Products ---
  Future<int> insertProduct(Product product) async {
    try {
      final db = await instance.database;
      return await db.insert('products', product.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      print('Error inserting product: $e');
      rethrow;
    }
  }

  Future<List<Product>> getAllProducts() async {
    try {
      final db = await instance.database;
      final result = await db.query('products');
      return result.map((json) => Product.fromMap(json)).toList();
    } catch (e) {
      print('Error getting products: $e');
      return [];
    }
  }

  Future<int> updateProduct(Product product) async {
    try {
      final db = await instance.database;
      return await db.update('products', product.toMap(),
          where: 'id = ?', whereArgs: [product.id]);
    } catch (e) {
      print('Error updating product: $e');
      rethrow;
    }
  }

  Future<int> deleteProduct(String id) async {
    try {
      final db = await instance.database;
      return await db.delete('products', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      print('Error deleting product: $e');
      rethrow;
    }
  }

  // --- CRUD for Parties ---
  Future<int> insertParty(Party party) async {
    try {
      final db = await instance.database;
      return await db.insert('parties', party.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      print('Error inserting party: $e');
      rethrow;
    }
  }

  Future<List<Party>> getAllParties() async {
    try {
      final db = await instance.database;
      final result = await db.query('parties');
      return result.map((json) => Party.fromMap(json)).toList();
    } catch (e) {
      print('Error getting parties: $e');
      return [];
    }
  }

  Future<int> updateParty(Party party) async {
    try {
      final db = await instance.database;
      return await db.update('parties', party.toMap(),
          where: 'id = ?', whereArgs: [party.id]);
    } catch (e) {
      print('Error updating party: $e');
      rethrow;
    }
  }

  Future<int> deleteParty(String id) async {
    try {
      final db = await instance.database;
      return await db.delete('parties', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      print('Error deleting party: $e');
      rethrow;
    }
  }

  // --- CRUD for Transactions ---
  Future<int> insertTransaction(AppTransaction transaction) async {
    try {
      final db = await instance.database;
      return await db.insert('transactions', transaction.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      print('Error inserting transaction: $e');
      rethrow;
    }
  }

  Future<List<AppTransaction>> getAllTransactions() async {
    try {
      final db = await instance.database;
      final result = await db.query('transactions');
      return result.map((json) => AppTransaction.fromMap(json)).toList();
    } catch (e) {
      print('Error getting transactions: $e');
      return [];
    }
  }

  Future<int> updateTransaction(AppTransaction transaction) async {
    try {
      final db = await instance.database;
      return await db.update('transactions', transaction.toMap(),
          where: 'id = ?', whereArgs: [transaction.id]);
    } catch (e) {
      print('Error updating transaction: $e');
      rethrow;
    }
  }

  Future<int> deleteTransaction(String id) async {
    try {
      final db = await instance.database;
      return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      print('Error deleting transaction: $e');
      rethrow;
    }
  }

  // --- CRUD for Staff ---
  Future<int> insertStaff(Staff staff) async {
    try {
      final db = await instance.database;
      return await db.insert('staff', staff.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      print('Error inserting staff: $e');
      rethrow;
    }
  }

  Future<List<Staff>> getAllStaff() async {
    try {
      final db = await instance.database;
      final result = await db.query('staff');
      return result.map((json) => Staff.fromMap(json)).toList();
    } catch (e) {
      print('Error getting staff: $e');
      return [];
    }
  }

  Future<int> updateStaff(Staff staff) async {
    try {
      final db = await instance.database;
      return await db.update('staff', staff.toMap(),
          where: 'id = ?', whereArgs: [staff.id]);
    } catch (e) {
      print('Error updating staff: $e');
      rethrow;
    }
  }

  Future<int> deleteStaff(String id) async {
    try {
      final db = await instance.database;
      return await db.delete('staff', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      print('Error deleting staff: $e');
      rethrow;
    }
  }

  // --- CRUD for Notes ---
  Future<int> insertNote(Note note) async {
    try {
      final db = await instance.database;
      return await db.insert('notes', note.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      print('Error inserting note: $e');
      rethrow;
    }
  }

  Future<List<Note>> getAllNotes() async {
    try {
      final db = await instance.database;
      final result = await db.query('notes');
      return result.map((json) => Note.fromMap(json)).toList();
    } catch (e) {
      print('Error getting notes: $e');
      return [];
    }
  }

  Future<int> updateNote(Note note) async {
    try {
      final db = await instance.database;
      return await db.update('notes', note.toMap(),
          where: 'id = ?', whereArgs: [note.id]);
    } catch (e) {
      print('Error updating note: $e');
      rethrow;
    }
  }

  Future<int> deleteNote(String id) async {
    try {
      final db = await instance.database;
      return await db.delete('notes', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      print('Error deleting note: $e');
      rethrow;
    }
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
