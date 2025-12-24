import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/billing_models.dart';

/// Hybrid local storage: shared_preferences on web, sqlite elsewhere.
class LocalStorageService {
  static const _prefsKey = 'saved_bills';

  Database? _db;
  bool _initialized = false;

  Future<void> _ensureDb() async {
    if (_initialized || kIsWeb) return;

    final isDesktop = defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
    if (isDesktop) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'bills.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE bills(id TEXT PRIMARY KEY, createdAt TEXT, payload TEXT NOT NULL)',
        );
      },
    );

    _initialized = true;
  }

  Future<List<Bill>> loadBills() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_prefsKey) ?? [];
      return stored.map(Bill.fromStorageString).toList();
    }

    await _ensureDb();
    final rows =
        await _db!.query('bills', orderBy: 'createdAt DESC, id DESC');
    return rows
        .map((row) => Bill.fromStorageString(row['payload'] as String))
        .toList();
  }

  Future<void> upsertBill(Bill bill) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getStringList(_prefsKey) ?? [];
      final map = {
        for (final entry in current)
          Bill.fromStorageString(entry).id: Bill.fromStorageString(entry),
      };
      map[bill.id] = bill;
      await prefs.setStringList(
        _prefsKey,
        map.values.map((b) => b.toStorageString()).toList(),
      );
      return;
    }

    await _ensureDb();
    await _db!.insert(
      'bills',
      {
        'id': bill.id,
        'createdAt': bill.createdAt.toIso8601String(),
        'payload': bill.toStorageString(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBill(String id) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getStringList(_prefsKey) ?? [];
      final filtered = current
          .map(Bill.fromStorageString)
          .where((bill) => bill.id != id)
          .map((bill) => bill.toStorageString())
          .toList();
      await prefs.setStringList(_prefsKey, filtered);
      return;
    }

    await _ensureDb();
    await _db!.delete('bills', where: 'id = ?', whereArgs: [id]);
  }
}
