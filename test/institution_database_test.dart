import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:myqr_getx/core/database/app_database.dart';
import 'package:myqr_getx/shared/models/recipient_institution_ids.dart';
import 'package:myqr_getx/shared/repositories/institution_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase appDatabase;
  late InstitutionRepository repository;

  AppDatabase openTestDatabase() =>
      AppDatabase(databaseFactory: databaseFactoryFfi, path: dbPath);

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('attoqr_institution_test_');
    dbPath = p.join(tempDir.path, AppDatabase.fileName);
    appDatabase = openTestDatabase();
    repository = InstitutionRepository(appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('uses an isolated temporary path, never the app database path', () {
    expect(dbPath, startsWith(tempDir.path));
  });

  test('creates the institutions table with the expected schema', () async {
    final db = await appDatabase.database;
    expect(await db.getVersion(), AppDatabase.schemaVersion);

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name != 'android_metadata'",
    );
    expect(tables.map((row) => row['name']), ['institutions']);

    final columns = await db.rawQuery('PRAGMA table_info(institutions)');
    expect(columns.map((c) => c['name']), ['code', 'name']);
    final code = columns.firstWhere((c) => c['name'] == 'code');
    final name = columns.firstWhere((c) => c['name'] == 'name');
    expect(code['type'], 'TEXT');
    expect(code['notnull'], 1);
    expect(code['pk'], 1);
    expect(name['type'], 'TEXT');
    expect(name['notnull'], 1);
  });

  test('seeds the predefined institutions on first creation', () async {
    final all = await repository.getAllInstitutions();
    expect(
      all.map((i) => '${i.code}|${i.name}'),
      [
        '0060|BRAC Bank PLC',
        '0085|Dhaka Bank PLC',
        '0095|Eastern Bank PLC',
        '0170|Prime Bank PLC',
        '0275|Meghna Bank PLC',
      ],
    );
    expect(all.length, RecipientInstitutionIds.all.length);
  });

  test('adds a valid institution with a trimmed name', () async {
    await repository.addInstitution(code: '1234', name: '  Test Bank PLC  ');

    final found = await repository.findByCode('1234');
    expect(found, isNotNull);
    expect(found!.name, 'Test Bank PLC');
    expect(await repository.institutionExists('1234'), isTrue);
  });

  test('preserves Unicode names without changing case', () async {
    await repository.addInstitution(code: '4321', name: 'সোনালী ব্যাংক pLc');
    expect((await repository.findByCode('4321'))!.name, 'সোনালী ব্যাংক pLc');
  });

  test('rejects duplicate codes and keeps the original row', () async {
    await expectLater(
      repository.addInstitution(code: '0060', name: 'Other Bank'),
      throwsA(isA<DuplicateInstitutionCodeException>()),
    );
    expect((await repository.findByCode('0060'))!.name, 'BRAC Bank PLC');
    expect((await repository.getAllInstitutions()).length, 5);
  });

  test('rejects invalid codes', () async {
    for (final code in ['', '123', '12345', '12a4', ' 123', '１２３４', '12.4']) {
      await expectLater(
        repository.addInstitution(code: code, name: 'Bank'),
        throwsA(isA<InvalidInstitutionCodeException>()),
        reason: 'code "$code"',
      );
    }
    expect((await repository.getAllInstitutions()).length, 5);
  });

  test('rejects empty and whitespace-only names', () async {
    for (final name in ['', '   ', '\t\n']) {
      await expectLater(
        repository.addInstitution(code: '5555', name: name),
        throwsA(isA<InvalidInstitutionNameException>()),
      );
    }
    expect(await repository.institutionExists('5555'), isFalse);
  });

  test('schema CHECK constraints reject invalid rows inserted directly', () async {
    final db = await appDatabase.database;
    for (final row in [
      {'code': '12a4', 'name': 'Bank'},
      {'code': '123', 'name': 'Bank'},
      {'code': '9999', 'name': '   '},
    ]) {
      await expectLater(
        db.insert('institutions', row),
        throwsA(isA<DatabaseException>()),
      );
    }
  });

  test('preserves leading zeros', () async {
    await repository.addInstitution(code: '0001', name: 'Zero Bank');
    final found = await repository.findByCode('0001');
    expect(found!.code, '0001');
    expect(await repository.findByCode('1'), isNull);
  });

  test('findByCode returns null for unknown codes', () async {
    expect(await repository.findByCode('9999'), isNull);
    expect(await repository.institutionExists('9999'), isFalse);
  });

  test('returns institutions ordered by code ascending', () async {
    await repository.addInstitution(code: '9000', name: 'Last Bank');
    await repository.addInstitution(code: '0001', name: 'First Bank');
    await repository.addInstitution(code: '0100', name: 'Middle Bank');

    final codes = (await repository.getAllInstitutions()).map((i) => i.code);
    expect(codes, ['0001', '0060', '0085', '0095', '0100', '0170', '0275', '9000']);
  });

  test('persists rows after reopening without duplicating seeds', () async {
    await repository.addInstitution(code: '7777', name: 'Persistent Bank');
    await appDatabase.close();

    appDatabase = openTestDatabase();
    repository = InstitutionRepository(appDatabase);

    final all = await repository.getAllInstitutions();
    expect(all.length, 6);
    expect(all.where((i) => i.code == '0060').length, 1);
    expect((await repository.findByCode('7777'))!.name, 'Persistent Bank');
  });

  test('concurrent first access opens a single connection', () async {
    final results = await Future.wait([
      appDatabase.database,
      appDatabase.database,
      appDatabase.database,
    ]);
    expect(identical(results[0], results[1]), isTrue);
    expect(identical(results[1], results[2]), isTrue);
  });

  test('wraps storage failures without leaking raw SQL errors', () async {
    final blocker = File(p.join(tempDir.path, 'not_a_directory'));
    await blocker.writeAsString('x');
    final brokenDb = AppDatabase(
      databaseFactory: databaseFactoryFfi,
      path: p.join(blocker.path, AppDatabase.fileName),
    );
    final brokenRepository = InstitutionRepository(brokenDb);
    await expectLater(
      brokenRepository.getAllInstitutions(),
      throwsA(isA<InstitutionStorageException>()),
    );
    await brokenDb.close();
  });
}
