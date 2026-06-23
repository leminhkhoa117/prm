import 'dart:async';
import 'dart:convert';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// DatabaseHelper: Hỗ trợ đa nền tảng.
/// - Mobile (Android/iOS): SQLite với file `mona_fashion.db`
/// - Web/Windows Desktop: SharedPreferences lưu JSON (fallback)
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static SharedPreferences? _prefs;

  // Keys cho SharedPreferences fallback
  static const String _keyCart    = 'db_cart_items';
  static const String _keyWishlist = 'db_wishlist';

  DatabaseHelper._init();

  // ============================================================
  // Khởi tạo Database
  // ============================================================
  bool get _useFallback => kIsWeb;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('mona_fashion.db');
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

  Future<void> _createDB(Database db, int version) async {
    // Bảng Cart Items
    await db.execute('''
      CREATE TABLE cart_items (
        id        INTEGER PRIMARY KEY AUTOINCREMENT,
        userId    TEXT NOT NULL,
        productId TEXT NOT NULL,
        productName TEXT NOT NULL,
        price     REAL NOT NULL,
        imageUrl  TEXT NOT NULL,
        size      TEXT NOT NULL,
        color     TEXT NOT NULL,
        quantity  INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Bảng Wishlist
    await db.execute('''
      CREATE TABLE wishlist (
        id        INTEGER PRIMARY KEY AUTOINCREMENT,
        userId    TEXT NOT NULL,
        productId TEXT NOT NULL,
        addedAt   TEXT NOT NULL
      )
    ''');
  }

  // ============================================================
  // SharedPreferences Fallback helper
  // ============================================================
  Future<SharedPreferences> get _sharedPrefs async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ============================================================
  // CART ITEMS
  // ============================================================

  /// Lấy toàn bộ sản phẩm trong giỏ hàng của userId
  Future<List<Map<String, dynamic>>> getCartItems(String userId) async {
    if (_useFallback) {
      final prefs = await _sharedPrefs;
      final raw = prefs.getString(_keyCart) ?? '[]';
      final List list = json.decode(raw) as List;
      return list
          .cast<Map<String, dynamic>>()
          .where((e) => e['userId'] == userId)
          .toList();
    }
    final db = await database;
    return await db.query(
      'cart_items',
      where: 'userId = ?',
      whereArgs: [userId],
    );
  }

  /// Thêm/cập nhật sản phẩm vào giỏ hàng
  Future<void> upsertCartItem(Map<String, dynamic> item) async {
    if (_useFallback) {
      final prefs = await _sharedPrefs;
      final raw = prefs.getString(_keyCart) ?? '[]';
      final List list = json.decode(raw) as List;
      final items = list.cast<Map<String, dynamic>>();

      final idx = items.indexWhere(
        (e) => e['userId'] == item['userId'] &&
               e['productId'] == item['productId'] &&
               e['size'] == item['size'] &&
               e['color'] == item['color'],
      );

      if (idx >= 0) {
        items[idx]['quantity'] = (items[idx]['quantity'] as int) + (item['quantity'] as int);
      } else {
        items.add(item);
      }
      await prefs.setString(_keyCart, json.encode(items));
      return;
    }

    final db = await database;
    final existing = await db.query(
      'cart_items',
      where: 'userId = ? AND productId = ? AND size = ? AND color = ?',
      whereArgs: [item['userId'], item['productId'], item['size'], item['color']],
    );

    if (existing.isNotEmpty) {
      final currentQty = existing.first['quantity'] as int;
      await db.update(
        'cart_items',
        {'quantity': currentQty + (item['quantity'] as int)},
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      await db.insert('cart_items', item, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  /// Cập nhật số lượng sản phẩm
  Future<void> updateCartItemQty(int id, int quantity) async {
    if (_useFallback) {
      final prefs = await _sharedPrefs;
      final raw = prefs.getString(_keyCart) ?? '[]';
      final List list = json.decode(raw) as List;
      final items = list.cast<Map<String, dynamic>>();
      for (var item in items) {
        if (item['id'] == id) item['quantity'] = quantity;
      }
      await prefs.setString(_keyCart, json.encode(items));
      return;
    }
    final db = await database;
    await db.update('cart_items', {'quantity': quantity}, where: 'id = ?', whereArgs: [id]);
  }

  /// Xóa một sản phẩm khỏi giỏ hàng
  Future<void> removeCartItem(int id) async {
    if (_useFallback) {
      final prefs = await _sharedPrefs;
      final raw = prefs.getString(_keyCart) ?? '[]';
      final List list = json.decode(raw) as List;
      final items = list.cast<Map<String, dynamic>>()
          .where((e) => e['id'] != id)
          .toList();
      await prefs.setString(_keyCart, json.encode(items));
      return;
    }
    final db = await database;
    await db.delete('cart_items', where: 'id = ?', whereArgs: [id]);
  }

  /// Xóa toàn bộ giỏ hàng của userId (sau khi đặt hàng)
  Future<void> clearCart(String userId) async {
    if (_useFallback) {
      final prefs = await _sharedPrefs;
      final raw = prefs.getString(_keyCart) ?? '[]';
      final List list = json.decode(raw) as List;
      final items = list.cast<Map<String, dynamic>>()
          .where((e) => e['userId'] != userId)
          .toList();
      await prefs.setString(_keyCart, json.encode(items));
      return;
    }
    final db = await database;
    await db.delete('cart_items', where: 'userId = ?', whereArgs: [userId]);
  }

  // ============================================================
  // WISHLIST
  // ============================================================

  Future<List<String>> getWishlistProductIds(String userId) async {
    if (_useFallback) {
      final prefs = await _sharedPrefs;
      final raw = prefs.getString(_keyWishlist) ?? '[]';
      final List list = json.decode(raw) as List;
      return list
          .cast<Map<String, dynamic>>()
          .where((e) => e['userId'] == userId)
          .map((e) => e['productId'] as String)
          .toList();
    }
    final db = await database;
    final result = await db.query(
      'wishlist',
      columns: ['productId'],
      where: 'userId = ?',
      whereArgs: [userId],
    );
    return result.map((e) => e['productId'] as String).toList();
  }

  Future<void> addToWishlist(String userId, String productId) async {
    final item = {
      'userId': userId,
      'productId': productId,
      'addedAt': DateTime.now().toIso8601String(),
    };

    if (_useFallback) {
      final prefs = await _sharedPrefs;
      final raw = prefs.getString(_keyWishlist) ?? '[]';
      final List list = json.decode(raw) as List;
      final items = list.cast<Map<String, dynamic>>();
      final exists = items.any((e) => e['userId'] == userId && e['productId'] == productId);
      if (!exists) {
        items.add(item);
        await prefs.setString(_keyWishlist, json.encode(items));
      }
      return;
    }
    final db = await database;
    await db.insert('wishlist', item, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> removeFromWishlist(String userId, String productId) async {
    if (_useFallback) {
      final prefs = await _sharedPrefs;
      final raw = prefs.getString(_keyWishlist) ?? '[]';
      final List list = json.decode(raw) as List;
      final items = list.cast<Map<String, dynamic>>()
          .where((e) => !(e['userId'] == userId && e['productId'] == productId))
          .toList();
      await prefs.setString(_keyWishlist, json.encode(items));
      return;
    }
    final db = await database;
    await db.delete(
      'wishlist',
      where: 'userId = ? AND productId = ?',
      whereArgs: [userId, productId],
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) await db.close();
  }
}
