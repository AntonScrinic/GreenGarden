import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../plant.dart';
import '../watering_log.dart';

class LocalDb {
  LocalDb({this.factory, this.filePath});
  final DatabaseFactory? factory;
  final String? filePath;
  Future<Database>? _database;

  Future<Database> get database => _database ??= _open();
  Future<Database> _open() async {
    final dbFactory = factory ?? databaseFactory;
    final file =
        filePath ??
        path.join(await dbFactory.getDatabasesPath(), 'green_garden.db');
    return dbFactory.openDatabase(
      file,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE plants (scope TEXT, id INTEGER, body TEXT NOT NULL, PRIMARY KEY(scope, id))',
          );
          await db.execute(
            'CREATE TABLE watering_logs (scope TEXT, id INTEGER, plant_id INTEGER, body TEXT NOT NULL, PRIMARY KEY(scope, id))',
          );
          await db.execute(
            'CREATE TABLE snapshots (scope TEXT, kind TEXT, cache_key TEXT, body TEXT NOT NULL, PRIMARY KEY(scope, kind, cache_key))',
          );
        },
      ),
    );
  }

  Future<dynamic> snapshot(String scope, String kind, String key) async {
    final rows = await (await database).query(
      'snapshots',
      where: 'scope=? AND kind=? AND cache_key=?',
      whereArgs: [scope, kind, key],
    );
    return rows.isEmpty ? null : jsonDecode(rows.first['body'] as String);
  }

  Future<void> putSnapshot(
    DatabaseExecutor db,
    String scope,
    String kind,
    String key,
    Object value,
  ) => db
      .insert('snapshots', {
        'scope': scope,
        'kind': kind,
        'cache_key': key,
        'body': jsonEncode(value),
      }, conflictAlgorithm: ConflictAlgorithm.replace)
      .then((_) {});

  Map<String, Object?> plantRow(String scope, Plant plant) => {
    'scope': scope,
    'id': plant.id,
    'body': jsonEncode({
      ...plant.toJson(),
      'id': plant.id,
      'userId': plant.userId,
    }),
  };
  Map<String, Object?> logRow(String scope, WateringLog log) => {
    'scope': scope,
    'id': log.id,
    'plant_id': log.plantId,
    'body': jsonEncode({...log.toJson(), 'id': log.id}),
  };

  Future<void> savePlants(String scope, String key, List<Plant> plants) async {
    await (await database).transaction((tx) async {
      for (final plant in plants) {
        await tx.insert(
          'plants',
          plantRow(scope, plant),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await putSnapshot(
        tx,
        scope,
        'plant_pages',
        key,
        plants.map((p) => p.id).toList(),
      );
      await putSnapshot(tx, scope, 'plants_known', '', true);
    });
  }

  Future<List<Plant>?> plants(
    String scope,
    String key, {
    required int page,
    required int limit,
    String? search,
  }) async {
    if (await snapshot(scope, 'plants_known', '') == null) return null;
    final rows = await (await database).query(
      'plants',
      where: 'scope=?',
      whereArgs: [scope],
      orderBy: 'id DESC',
    );
    final plants = rows
        .map(
          (row) => Plant.fromJson(
            jsonDecode(row['body'] as String) as Map<String, dynamic>,
          ),
        )
        .toList();
    final ids = await snapshot(scope, 'plant_pages', key) as List?;
    if (ids != null) {
      final byId = {for (final p in plants) p.id: p};
      return [
        for (final id in ids)
          if (byId[id] != null) byId[id]!,
      ];
    }
    final query = (search ?? '').toLowerCase();
    return plants
        .where(
          (p) =>
              p.name.toLowerCase().contains(query) ||
              p.species.toLowerCase().contains(query),
        )
        .skip((page - 1) * limit)
        .take(limit)
        .toList();
  }

  Future<Plant?> plant(String scope, int id) async {
    final rows = await (await database).query(
      'plants',
      where: 'scope=? AND id=?',
      whereArgs: [scope, id],
    );
    return rows.isEmpty
        ? null
        : Plant.fromJson(
            jsonDecode(rows.first['body'] as String) as Map<String, dynamic>,
          );
  }

  Future<void> savePlant(
    String scope,
    Plant plant, {
    bool created = false,
    bool invalidatePages = true,
  }) async {
    await (await database).transaction((tx) async {
      await tx.insert(
        'plants',
        plantRow(scope, plant),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (invalidatePages) {
        await tx.delete(
          'snapshots',
          where: 'scope=? AND kind=?',
          whereArgs: [scope, 'plant_pages'],
        );
      }
      await putSnapshot(tx, scope, 'plants_known', '', true);
      if (created) await _adjustCount(tx, scope, 1);
    });
  }

  Future<void> _adjustCount(
    DatabaseExecutor tx,
    String scope,
    int delta,
  ) async {
    final rows = await tx.query(
      'snapshots',
      where: 'scope=? AND kind=?',
      whereArgs: [scope, 'plant_count'],
    );
    if (rows.isNotEmpty) {
      final count = jsonDecode(rows.first['body'] as String) as int;
      await putSnapshot(
        tx,
        scope,
        'plant_count',
        '',
        (count + delta).clamp(0, 1 << 53),
      );
    }
  }

  Future<void> deletePlant(String scope, int id) async {
    await (await database).transaction((tx) async {
      await tx.delete(
        'plants',
        where: 'scope=? AND id=?',
        whereArgs: [scope, id],
      );
      await tx.delete(
        'watering_logs',
        where: 'scope=? AND plant_id=?',
        whereArgs: [scope, id],
      );
      await tx.delete(
        'snapshots',
        where: 'scope=? AND kind=?',
        whereArgs: [scope, 'plant_pages'],
      );
      await tx.delete(
        'snapshots',
        where: 'scope=? AND kind=? AND cache_key=?',
        whereArgs: [scope, 'logs', '$id'],
      );
      await _adjustCount(tx, scope, -1);
    });
  }

  Future<void> saveLogs(
    String scope,
    int? plantId,
    List<WateringLog> logs,
  ) async {
    await (await database).transaction((tx) async {
      await tx.delete(
        'watering_logs',
        where: plantId == null ? 'scope=?' : 'scope=? AND plant_id=?',
        whereArgs: [scope, ?plantId],
      );
      for (final log in logs) {
        await tx.insert(
          'watering_logs',
          logRow(scope, log),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await putSnapshot(
        tx,
        scope,
        'logs',
        plantId == null ? 'all' : '$plantId',
        true,
      );
    });
  }

  Future<List<WateringLog>?> logs(String scope, int? plantId) async {
    if (await snapshot(scope, 'logs', plantId == null ? 'all' : '$plantId') ==
            null &&
        (plantId == null || await snapshot(scope, 'logs', 'all') == null)) {
      return null;
    }
    final rows = await (await database).query(
      'watering_logs',
      where: plantId == null ? 'scope=?' : 'scope=? AND plant_id=?',
      whereArgs: [scope, ?plantId],
    );
    final logs = rows
        .map(
          (row) => WateringLog.fromJson(
            jsonDecode(row['body'] as String) as Map<String, dynamic>,
          ),
        )
        .toList();
    logs.sort((a, b) => b.date.compareTo(a.date));
    return logs;
  }

  Future<void> saveLog(String scope, WateringLog log) async {
    await (await database).insert(
      'watering_logs',
      logRow(scope, log),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteLog(String scope, int id) async {
    await (await database).delete(
      'watering_logs',
      where: 'scope=? AND id=?',
      whereArgs: [scope, id],
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) await (await db).close();
    _database = null;
  }
}
