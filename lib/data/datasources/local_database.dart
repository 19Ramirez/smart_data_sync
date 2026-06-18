import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/digest_model.dart';

class LocalDatabase {
  static final LocalDatabase _instance = LocalDatabase._internal();
  factory LocalDatabase() => _instance;
  LocalDatabase._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'digests.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE digests(
        local_id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id INTEGER,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL,
        sync_status INTEGER DEFAULT 0,
        operation TEXT DEFAULT 'add',
        updated_at TEXT
      )
    ''');
    
    await db.execute('''
      CREATE INDEX idx_sync_status ON digests(sync_status)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE digests ADD COLUMN operation TEXT DEFAULT "add"');
      await db.execute('ALTER TABLE digests ADD COLUMN updated_at TEXT');
    }
  }

  Future<int> insertDigest(DigestModel digest) async {
    Database db = await database;
    return await db.insert('digests', digest.toMap());
  }

  Future<void> updateDigest(DigestModel digest) async {
    Database db = await database;
    await db.update(
      'digests',
      digest.toMap(),
      where: 'local_id = ?',
      whereArgs: [digest.localId],
    );
  }

  Future<void> markDigestForDeletion(int localId) async {
    Database db = await database;
    await db.update(
      'digests',
      {
        'operation': 'delete',
        'sync_status': 0,
      },
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  Future<List<DigestModel>> getAllDigests() async {
    Database db = await database;
    try {
      final List<Map<String, dynamic>> maps = await db.query(
        'digests',
        orderBy: 'created_at DESC',
      );
      return List.generate(maps.length, (i) {
        return DigestModel.fromMap(maps[i]);
      });
    } catch (e) {
      print('Error obteniendo digests: $e');
      return [];
    }
  }

  Future<List<DigestModel>> getPendingDigests() async {
    Database db = await database;
    try {
      final List<Map<String, dynamic>> maps = await db.query(
        'digests',
        where: 'sync_status = ?',
        whereArgs: [0],
        orderBy: 'created_at ASC',
      );
      return List.generate(maps.length, (i) {
        return DigestModel.fromMap(maps[i]);
      });
    } catch (e) {
      print('Error obteniendo pendientes: $e');
      return [];
    }
  }

  Future<void> updateSyncStatus(int localId, int status, {int? serverId}) async {
    Database db = await database;
    try {
      Map<String, dynamic> values = {
        'sync_status': status,
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (serverId != null) {
        values['server_id'] = serverId;
        values['operation'] = 'add';
      }
      await db.update(
        'digests',
        values,
        where: 'local_id = ?',
        whereArgs: [localId],
      );
    } catch (e) {
      print('Error actualizando estado: $e');
    }
  }

  Future<void> deleteDigest(int localId) async {
    Database db = await database;
    await db.delete(
      'digests',
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  Future<int> countPendingDigests() async {
    Database db = await database;
    final result = await db.query(
      'digests',
      columns: ['COUNT(*) as count'],
      where: 'sync_status = ?',
      whereArgs: [0],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<DigestModel?> getDigestByServerId(int serverId) async {
    Database db = await database;
    final result = await db.query(
      'digests',
      where: 'server_id = ?',
      whereArgs: [serverId],
    );
    if (result.isNotEmpty) {
      return DigestModel.fromMap(result.first);
    }
    return null;
  }

  Future<void> clearDatabase() async {
    Database db = await database;
    await db.delete('digests');
  }
}