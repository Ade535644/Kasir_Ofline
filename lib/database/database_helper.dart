import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/product_model.dart';
import '../models/transaction_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('kasir_offline.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getApplicationDocumentsDirectory();
    final path = join(dbPath.path, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const realType = 'REAL NOT NULL';
    const intType = 'INTEGER NOT NULL';

    await db.execute('''
      CREATE TABLE produk (
        id $idType,
        nama_produk $textType,
        kategori $textType,
        harga $realType,
        stok $intType
      )
    ''');

    await db.execute('''
      CREATE TABLE transaksi (
        id $idType,
        tanggal $textType,
        total_harga $realType
      )
    ''');

    await db.execute('''
      CREATE TABLE detail_transaksi (
        id $idType,
        transaksi_id $intType,
        produk_id $intType,
        qty $intType,
        subtotal $realType,
        FOREIGN KEY (transaksi_id) REFERENCES transaksi (id) ON DELETE CASCADE,
        FOREIGN KEY (produk_id) REFERENCES produk (id)
      )
    ''');
  }

  // --- Product Operations ---

  Future<int> createProduct(Product product) async {
    final db = await instance.database;
    return await db.insert('produk', product.toMap());
  }

  Future<Product?> readProduct(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'produk',
      columns: ['id', 'nama_produk', 'kategori', 'harga', 'stok'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Product.fromMap(maps.first);
    } else {
      return null;
    }
  }

  Future<List<Product>> readAllProducts() async {
    final db = await instance.database;
    final orderBy = 'nama_produk ASC';
    final result = await db.query('produk', orderBy: orderBy);

    return result.map((json) => Product.fromMap(json)).toList();
  }

  Future<int> updateProduct(Product product) async {
    final db = await instance.database;

    return await db.update(
      'produk',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await instance.database;

    return await db.delete(
      'produk',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> countProducts() async {
    final db = await instance.database;
    var x = await db.rawQuery('SELECT COUNT (*) from produk');
    int count = Sqflite.firstIntValue(x) ?? 0;
    return count;
  }

  // --- Transaction Operations ---

  Future<int> createTransaction(TransactionModel transaction, List<TransactionDetail> details) async {
    final db = await instance.database;
    int transactionId = 0;

    await db.transaction((txn) async {
      transactionId = await txn.insert('transaksi', transaction.toMap());

      for (var detail in details) {
        final detailMap = detail.toMap();
        detailMap['transaksi_id'] = transactionId;
        await txn.insert('detail_transaksi', detailMap);
        
        // Update stock? Requirements say stock is optional but if we track it:
        // await txn.rawUpdate(
        //   'UPDATE produk SET stok = stok - ? WHERE id = ?',
        //   [detail.qty, detail.produkId]    
        // );
        // Implementing simple decrement for now as requested "Stok (opsional)" but good to have.
         await txn.rawUpdate(
           'UPDATE produk SET stok = stok - ? WHERE id = ?',
           [detail.qty, detail.produkId]    
         );
      }
    });
    return transactionId;
  }

  Future<List<TransactionModel>> readAllTransactions() async {
    final db = await instance.database;
    final orderBy = 'tanggal DESC';
    final result = await db.query('transaksi', orderBy: orderBy);

    return result.map((json) => TransactionModel.fromMap(json)).toList();
  }
  
  Future<List<TransactionModel>> readTransactionsByDate(String date) async {
    // date format YYYY-MM-DD
    final db = await instance.database;
    final result = await db.query(
      'transaksi',
      where: 'tanggal LIKE ?',
      whereArgs: ['$date%'],
      orderBy: 'tanggal DESC'
    );
    return result.map((json) => TransactionModel.fromMap(json)).toList();
  }

  Future<List<TransactionDetail>> readTransactionDetails(int transactionId) async {
      final db = await instance.database;
      final result = await db.rawQuery('''
        SELECT dt.*, p.nama_produk as product_name 
        FROM detail_transaksi dt
        JOIN produk p ON dt.produk_id = p.id
        WHERE dt.transaksi_id = ?
      ''', [transactionId]);
      
      return result.map((json) => TransactionDetail.fromMap(json)).toList();
  }

  // --- Dashboard/Report Stats ---

  Future<double> getTodayRevenue(String dateStr) async {
    // dateStr in YYYY-MM-DD format
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT SUM(total_harga) as total 
      FROM transaksi 
      WHERE tanggal LIKE ?
    ''', ['$dateStr%']);
    
    if (result.first['total'] != null) {
      return (result.first['total'] as num).toDouble();
    }
    return 0.0;
  }

  Future<int> getTodayTransactionCount(String dateStr) async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) as count 
      FROM transaksi 
      WHERE tanggal LIKE ?
    ''', ['$dateStr%']);

    return Sqflite.firstIntValue(result) ?? 0;
  }
  
  Future<double> getTotalRevenue() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT SUM(total_harga) as total FROM transaksi');
    if (result.first['total'] != null) {
      return (result.first['total'] as num).toDouble();
    }
    return 0.0;
  }
}
