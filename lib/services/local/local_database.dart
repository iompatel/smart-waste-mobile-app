import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalDatabase {
  LocalDatabase._(this._db, {required this.filePath});

  static const schemaVersion = 1;
  static const fileName = 'smart_waste_mobile.db';

  final Database _db;
  final String filePath;

  Database get db => _db;

  static Future<LocalDatabase> open() async {
    final databasesPath = await getDatabasesPath();
    final filePath = p.join(databasesPath, fileName);

    final db = await openDatabase(
      filePath,
      version: schemaVersion,
      onCreate: (db, version) async {
        await _createSchema(db);
      },
    );

    final database = LocalDatabase._(db, filePath: filePath);
    await database._seedIfNeeded();
    return database;
  }

  Future<void> close() => _db.close();

  Future<int> nextId(String key) async {
    return _db.transaction<int>((txn) async {
      final existing = await txn.query(
        'counters',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: [key],
        limit: 1,
      );

      final currentValue = existing.isEmpty ? 0 : (existing.first['value'] as num?)?.toInt() ?? 0;
      final nextValue = currentValue + 1;

      if (existing.isEmpty) {
        await txn.insert('counters', {'key': key, 'value': nextValue});
      } else {
        await txn.update('counters', {'value': nextValue}, where: 'key = ?', whereArgs: [key]);
      }

      return nextValue;
    });
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
CREATE TABLE counters (
  key TEXT PRIMARY KEY,
  value INTEGER NOT NULL
)
''');

    await db.execute('''
CREATE TABLE users (
  id INTEGER PRIMARY KEY,
  firstName TEXT NOT NULL,
  lastName TEXT NOT NULL,
  gender TEXT NOT NULL,
  mobile TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  passwordHash TEXT NOT NULL,
  role TEXT NOT NULL,
  address TEXT NOT NULL,
  profileImage TEXT,
  createdAt TEXT NOT NULL,
  updatedAt TEXT NOT NULL,
  lastLoginAt TEXT
)
''');

    await db.execute('''
CREATE TABLE tickets (
  id INTEGER PRIMARY KEY,
  ticketCode TEXT NOT NULL UNIQUE,
  userId INTEGER NOT NULL,
  workerId INTEGER,
  wasteType TEXT NOT NULL,
  description TEXT NOT NULL,
  mediaData TEXT,
  locationAddress TEXT NOT NULL,
  status TEXT NOT NULL,
  priority TEXT NOT NULL,
  createdAt TEXT NOT NULL,
  updatedAt TEXT NOT NULL
)
''');

    await db.execute('''
CREATE TABLE hire_requests (
  id INTEGER PRIMARY KEY,
  requestCode TEXT NOT NULL UNIQUE,
  userId INTEGER NOT NULL,
  requesterName TEXT NOT NULL,
  requesterMobile TEXT NOT NULL,
  requesterEmail TEXT NOT NULL,
  requesterAddress TEXT NOT NULL,
  title TEXT,
  purpose TEXT NOT NULL,
  workAddress TEXT NOT NULL,
  status TEXT NOT NULL,
  assignedWorkerId INTEGER,
  assignedByAdminId INTEGER,
  assignedAt TEXT,
  completedAt TEXT,
  createdAt TEXT NOT NULL,
  updatedAt TEXT NOT NULL
)
''');

    await db.execute('''
CREATE TABLE notifications (
  id INTEGER PRIMARY KEY,
  userId INTEGER,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  createdAt TEXT NOT NULL
)
''');

    await db.execute('''
CREATE TABLE notification_reads (
  notificationId INTEGER NOT NULL,
  userId INTEGER NOT NULL,
  PRIMARY KEY (notificationId, userId)
)
''');

    await db.execute('''
CREATE TABLE admin_activities (
  id INTEGER PRIMARY KEY,
  adminId INTEGER NOT NULL,
  adminName TEXT NOT NULL,
  sessionLabel TEXT,
  action TEXT NOT NULL,
  targetType TEXT,
  targetId INTEGER,
  summary TEXT NOT NULL,
  createdAt TEXT NOT NULL
)
''');

    await db.execute('''
CREATE TABLE sessions (
  token TEXT PRIMARY KEY,
  userId INTEGER NOT NULL,
  sessionLabel TEXT,
  createdAt TEXT NOT NULL
)
''');
  }

  Future<void> reset() async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _db.transaction((txn) async {
      await txn.delete('sessions');
      await txn.delete('notification_reads');
      await txn.delete('notifications');
      await txn.delete('admin_activities');
      await txn.delete('tickets');
      await txn.delete('hire_requests');
      await txn.delete('users');
      await txn.delete('counters');

      await _seedDemoData(txn, now: now);
    });
  }

  Future<void> _seedIfNeeded() async {
    final count = Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM users')) ?? 0;
    if (count > 0) return;

    await _db.transaction((txn) async {
      final now = DateTime.now().toUtc().toIso8601String();
      await _seedDemoData(txn, now: now);
    });
  }

  Future<void> _seedDemoData(DatabaseExecutor executor, {required String now}) async {
    String hashPassword(String value) {
      return crypto.sha256.convert(utf8.encode(value)).toString();
    }

    await executor.insert('counters', {'key': 'users', 'value': 3}, conflictAlgorithm: ConflictAlgorithm.replace);
    await executor.insert('counters', {'key': 'tickets', 'value': 0}, conflictAlgorithm: ConflictAlgorithm.replace);
    await executor.insert('counters', {'key': 'notifications', 'value': 0}, conflictAlgorithm: ConflictAlgorithm.replace);
    await executor.insert('counters', {'key': 'hireRequests', 'value': 0}, conflictAlgorithm: ConflictAlgorithm.replace);
    await executor.insert('counters', {'key': 'adminActivities', 'value': 0}, conflictAlgorithm: ConflictAlgorithm.replace);

    Future<void> insertUser({
      required int id,
      required String firstName,
      required String lastName,
      required String email,
      required String password,
      required String role,
    }) async {
      await executor.insert(
        'users',
        {
          'id': id,
          'firstName': firstName,
          'lastName': lastName,
          'gender': 'Other',
          'mobile': '9999999999',
          'email': email.trim().toLowerCase(),
          'passwordHash': hashPassword(password),
          'role': role,
          'address': 'Smart Waste City',
          'profileImage': null,
          'createdAt': now,
          'updatedAt': now,
          'lastLoginAt': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await insertUser(
      id: 1,
      firstName: 'Admin',
      lastName: 'User',
      email: 'admin@smartwaste.com',
      password: 'admin123',
      role: 'admin',
    );

    await insertUser(
      id: 2,
      firstName: 'Worker',
      lastName: 'User',
      email: 'worker@smartwaste.com',
      password: 'worker123',
      role: 'worker',
    );

    await insertUser(
      id: 3,
      firstName: 'Demo',
      lastName: 'User',
      email: 'user@smartwaste.com',
      password: 'user123',
      role: 'user',
    );
  }
}
