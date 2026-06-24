import 'dart:async';
import 'dart:convert';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// DatabaseHelper: Hỗ trợ đa nền tảng.
/// - Mobile (Android/iOS): SQLite với file `mona_fashion.db`
/// - Web/Windows Desktop: SharedPreferences lưu JSON (fallback)
///
/// Lưu ý: Cart đã được migrate sang Firestore.
/// DatabaseHelper hiện chỉ quản lý Wishlist (local).
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static SharedPreferences? _prefs;

  // Keys cho SharedPreferences fallback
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
    // Bảng Wishlist (Cart đã migrate sang Firestore)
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
