import 'dart:io';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/import_check.dart';
import '../domain/student_csv.dart';
import '../domain/student_import.dart';
import '../domain/student_import_repository.dart';

class StudentImportRepositoryImpl implements StudentImportRepository {
  StudentImportRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Future<List<ImportRow>> readFile(String path) async {
    final file = File(path);
    if (!await file.exists()) throw const ImportException('The file was not found.');
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on FileSystemException {
      throw const ImportException(
        'The file could not be opened. If it is open in Excel, close it and try again.',
      );
    }
    return StudentCsv.parse(bytes);
  }

  @override
  Future<ImportContext> loadContext() async {
    final students = _db.studentsDao;
    final classes = await students.classes();
    final sections = await students.allSections();
    final classById = {for (final c in classes) c.id: importNameKey(c.name)};
    return ImportContext(
      admissionNos: {for (final no in await students.allAdmissionNos()) no.trim()},
      studentKeys: {
        for (final (name, father) in await students.allNamesWithFather())
          studentKey(name, father),
      },
      classNames: classById.values.toSet(),
      sectionNames: {
        for (final s in sections) '${classById[s.classId]}|${importNameKey(s.name)}',
      },
    );
  }

  @override
  Future<ImportResult> importRows(List<ImportRow> rows) {
    return _db.transaction(() async {
      final context = await loadContext();
      final problems = ImportCheck.problems(rows, context);
      if (rows.isEmpty) throw const ImportException('There are no students to save.');
      if (problems.isNotEmpty) {
        throw ImportException(
          '${problems.length} rows still have problems. Fix them first.',
        );
      }

      final classIds = <String, int>{};
      final sectionIds = <String, int>{};
      for (final c in await _db.studentsDao.classes()) {
        classIds.putIfAbsent(importNameKey(c.name), () => c.id);
      }
      for (final s in await _db.studentsDao.allSections()) {
        sectionIds.putIfAbsent('${s.classId}|${importNameKey(s.name)}', () => s.id);
      }

      var nextNo = _biggestNumber([
        ...context.admissionNos,
        for (final r in rows) r.admissionNo.trim(),
      ]);
      var classesAdded = 0;
      var sectionsAdded = 0;

      for (final r in rows) {
        final classKey = importNameKey(r.className);
        var classId = classIds[classKey];
        if (classId == null) {
          final order = await _db.classesDao.nextSortOrder();
          classId = await _db.classesDao.insertClass(r.className.trim(), order);
          classIds[classKey] = classId;
          classesAdded++;
        }

        int? sectionId;
        final sectionName = r.sectionName.trim();
        if (sectionName.isNotEmpty) {
          final sectionKey = '$classId|${importNameKey(sectionName)}';
          sectionId = sectionIds[sectionKey];
          if (sectionId == null) {
            sectionId = await _db.classesDao.insertSection(classId, sectionName, null);
            sectionIds[sectionKey] = sectionId;
            sectionsAdded++;
          }
        }

        var admissionNo = r.admissionNo.trim();
        if (admissionNo.isEmpty) admissionNo = '${++nextNo}';

        await _db.studentsDao.insertStudent(
          StudentsCompanion.insert(
            admissionNo: admissionNo,
            name: r.name.trim(),
            fatherName: Value(r.fatherName.trim()),
            gender: Value(r.gender == 'female' ? 'female' : 'male'),
            phone: Value(r.phone.trim()),
            classId: Value(classId),
            sectionId: Value(sectionId),
          ),
        );
      }

      return ImportResult(
        studentsAdded: rows.length,
        classesAdded: classesAdded,
        sectionsAdded: sectionsAdded,
      );
    });
  }

  static int _biggestNumber(Iterable<String> numbers) {
    var biggest = 0;
    for (final no in numbers) {
      final n = int.tryParse(no);
      if (n != null && n > biggest) biggest = n;
    }
    return biggest;
  }
}
