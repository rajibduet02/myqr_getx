import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../shared/models/recipient_institution_ids.dart';

/// Single local SQLite database for AttoQR (`attoqr.db`).
///
/// Holds non-secret reference data only. Signing keys stay in secure storage.
class AppDatabase {
  AppDatabase({DatabaseFactory? databaseFactory, String? path})
      : _databaseFactory = databaseFactory,
        _path = path;

  static const fileName = 'attoqr.db';
  static const schemaVersion = 1;

  static const institutionsTable = 'institutions';

  static const createInstitutionsTableSql = '''
CREATE TABLE institutions (
    code TEXT NOT NULL PRIMARY KEY,
    name TEXT NOT NULL
        CHECK (length(trim(name)) > 0),
    CHECK (
        length(code) = 4
        AND code NOT GLOB '*[^0-9]*'
    )
)''';

  final DatabaseFactory? _databaseFactory;
  final String? _path;
  Future<Database>? _opening;

  /// Opens the database once; concurrent callers share the same future.
  /// A failed open is not cached, so a later call can retry.
  Future<Database> get database {
    final pending = _opening ??= _open();
    return pending.catchError((Object error, StackTrace stackTrace) {
      if (identical(_opening, pending)) {
        _opening = null;
      }
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<Database> _open() async {
    final factory = _databaseFactory ?? databaseFactory;
    final path = _path ?? join(await factory.getDatabasesPath(), fileName);
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: _onCreate,
      ),
    );
  }

  /// sqflite runs [onCreate] inside a transaction, so schema and seed data
  /// are committed together or not at all.
  static Future<void> _onCreate(Database db, int version) async {
    await db.execute(createInstitutionsTableSql);
    final batch = db.batch();
    for (final institution in RecipientInstitutionIds.all) {
      batch.insert(institutionsTable, {
        'code': institution.code,
        'name': institution.name,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    final pending = _opening;
    _opening = null;
    if (pending == null) {
      return;
    }
    try {
      final db = await pending;
      await db.close();
    } catch (_) {
      // Nothing to close when opening failed.
    }
  }
}
