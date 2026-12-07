import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../models/recipient_institution_ids.dart';

sealed class InstitutionRepositoryException implements Exception {
  const InstitutionRepositoryException();
}

class InvalidInstitutionCodeException extends InstitutionRepositoryException {
  const InvalidInstitutionCodeException();
}

class InvalidInstitutionNameException extends InstitutionRepositoryException {
  const InvalidInstitutionNameException();
}

class DuplicateInstitutionCodeException extends InstitutionRepositoryException {
  const DuplicateInstitutionCodeException(this.code);

  final String code;
}

class InstitutionStorageException extends InstitutionRepositoryException {
  const InstitutionStorageException(this.cause);

  final Object cause;
}

/// Acquirer institutions stored in the local `institutions` table.
class InstitutionRepository {
  InstitutionRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  static final _codePattern = RegExp(r'^[0-9]{4}$');

  static bool isValidCode(String code) => _codePattern.hasMatch(code);

  Future<List<RecipientInstitutionId>> getAllInstitutions() {
    return _guard(() async {
      final db = await _appDatabase.database;
      final rows = await db.query(
        AppDatabase.institutionsTable,
        columns: const ['code', 'name'],
        orderBy: 'code ASC',
      );
      return rows.map(_fromRow).toList(growable: false);
    });
  }

  Future<RecipientInstitutionId?> findByCode(String code) {
    return _guard(() async {
      final db = await _appDatabase.database;
      final rows = await db.query(
        AppDatabase.institutionsTable,
        columns: const ['code', 'name'],
        where: 'code = ?',
        whereArgs: [code],
        limit: 1,
      );
      return rows.isEmpty ? null : _fromRow(rows.first);
    });
  }

  Future<bool> institutionExists(String code) async {
    return await findByCode(code) != null;
  }

  /// Inserts a new institution. Never replaces an existing code.
  Future<void> addInstitution({
    required String code,
    required String name,
  }) async {
    if (!isValidCode(code)) {
      throw const InvalidInstitutionCodeException();
    }
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const InvalidInstitutionNameException();
    }

    await _guard(() async {
      final db = await _appDatabase.database;
      try {
        await db.insert(
          AppDatabase.institutionsTable,
          {'code': code, 'name': trimmedName},
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      } on DatabaseException catch (error) {
        if (error.isUniqueConstraintError()) {
          throw DuplicateInstitutionCodeException(code);
        }
        rethrow;
      }
    });
  }

  static RecipientInstitutionId _fromRow(Map<String, Object?> row) {
    return RecipientInstitutionId(
      code: row['code']! as String,
      name: row['name']! as String,
    );
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on InstitutionRepositoryException {
      rethrow;
    } catch (error) {
      throw InstitutionStorageException(error);
    }
  }
}
