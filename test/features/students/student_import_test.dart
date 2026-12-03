import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqani/core/database/app_database.dart' hide Student;
import 'package:haqani/features/students/data/student_import_repository_impl.dart';
import 'package:haqani/features/students/data/students_repository_impl.dart';
import 'package:haqani/features/students/domain/import_check.dart';
import 'package:haqani/features/students/domain/student.dart';
import 'package:haqani/features/students/domain/student_csv.dart';
import 'package:haqani/features/students/domain/student_import.dart';
import 'package:haqani/features/students/presentation/cubit/student_import_cubit.dart';
import 'package:haqani/features/students/presentation/cubit/student_import_state.dart';

List<int> _bytes(String text, {bool bom = false}) =>
    [if (bom) ...[0xEF, 0xBB, 0xBF], ...utf8.encode(text)];

void main() {
  group('StudentCsv.parse', () {
    test('reads columns by title, in any order, with BOM and quotes', () {
      final rows = StudentCsv.parse(_bytes(
        'Student Name,Class,Section,Admission No,Father Name,Gender,Phone\r\n'
        '"Khan, Ali",Play,A,826,Imran,Boy,0300-1234567\r\n'
        '\r\n'
        'Ayesha,Play,B,,"Jan ""Gul""",F,\r\n',
        bom: true,
      ));
      expect(rows, hasLength(2));
      expect(rows[0].name, 'Khan, Ali');
      expect(rows[0].className, 'Play');
      expect(rows[0].admissionNo, '826');
      expect(rows[0].gender, 'male');
      expect(rows[0].phone, '0300-1234567');
      expect(rows[1].fatherName, 'Jan "Gul"');
      expect(rows[1].gender, 'female');
      expect(rows[1].admissionNo, '');
      expect(rows.map((r) => r.key), [0, 1]);
    });

    test('works with semicolons, other titles and Urdu names', () {
      final rows = StudentCsv.parse(_bytes("Class;Name;Father's Name\nNursery;علی;احمد"));
      expect(rows.single.name, 'علی');
      expect(rows.single.fatherName, 'احمد');
      expect(rows.single.sectionName, '');
    });

    test('reads old Excel (not UTF-8) files', () {
      final rows = StudentCsv.parse(latin1.encode('Class,Student Name\nOne,Zoë'));
      expect(rows.single.name, 'Zoë');
    });

    test('fails with a clear message when the name column or rows are missing', () {
      expect(() => StudentCsv.parse(_bytes('')), throwsA(isA<ImportException>()));
      expect(
        () => StudentCsv.parse(_bytes('Class,Roll\nOne,1')),
        throwsA(isA<ImportException>()),
      );
      expect(
        () => StudentCsv.parse(_bytes('Class,Student Name\n,\n')),
        throwsA(isA<ImportException>()),
      );
    });

    test('sample file has only the column titles', () {
      final rows = utf8.decode(StudentCsv.sampleBytes().sublist(3)).trim().split('\r\n');
      expect(rows, [StudentCsv.headers.join(',')]);
    });
  });

  group('ImportCheck', () {
    const app = ImportContext(
      admissionNos: {'100'},
      studentKeys: {'old child|old father'},
      classNames: {'play'},
      sectionNames: {'play|a'},
    );

    test('finds missing values, used numbers, repeats and bad phones', () {
      final rows = [
        const ImportRow(key: 0, className: 'Play', name: 'Ali', admissionNo: '100'),
        const ImportRow(key: 1, className: '', name: ''),
        const ImportRow(key: 2, className: 'Play', name: 'Sana', admissionNo: '5'),
        const ImportRow(key: 3, className: 'Play', name: 'Hiba', admissionNo: '5'),
        const ImportRow(key: 4, className: 'One', name: ' OLD  child', fatherName: 'Old Father'),
        const ImportRow(key: 5, className: 'One', name: 'Dua', fatherName: 'Ahmad'),
        const ImportRow(key: 6, className: 'one', name: 'dua', fatherName: 'ahmad'),
        const ImportRow(key: 7, className: 'One', name: 'Umar', phone: '12345'),
        const ImportRow(key: 8, className: 'One', name: 'Fine'),
      ];
      final problems = ImportCheck.problems(rows, app);
      expect(problems[0], ['Admission no 100 is already used in the app']);
      expect(problems[1], ['Student name is missing', 'Class is missing']);
      expect(problems[2], ['Admission no 5 is used more than once in this list']);
      expect(problems[3], hasLength(1));
      expect(problems[4]!.single, contains('already in the app'));
      expect(problems[5], ['This student is written twice in this class']);
      expect(problems[6], hasLength(1));
      expect(problems[7]!.single, startsWith('Phone:'));
      expect(problems.containsKey(8), isFalse);
    });

    test('lists classes and sections that will be made', () {
      final rows = [
        const ImportRow(key: 0, className: 'Play', sectionName: 'A'),
        const ImportRow(key: 1, className: 'Play', sectionName: 'B'),
        const ImportRow(key: 2, className: 'Nursery', sectionName: 'A'),
        const ImportRow(key: 3, className: 'nursery ', sectionName: 'a'),
        const ImportRow(key: 4, className: 'One'),
      ];
      expect(ImportCheck.newClasses(rows, app), ['Nursery', 'One']);
      expect(ImportCheck.newSections(rows, app), ['Play - B', 'Nursery - A']);
    });
  });

  group('repository and cubit', () {
    late AppDatabase db;
    late Directory temp;
    late StudentImportRepositoryImpl repo;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      temp = await Directory.systemTemp.createTemp('import_test');
      repo = StudentImportRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
      await temp.delete(recursive: true);
    });

    Future<String> csvFile(String text) async {
      final file = File('${temp.path}/students.csv');
      await file.writeAsBytes(_bytes(text, bom: true));
      return file.path;
    }

    test('saves rows, makes classes and sections, gives free numbers', () async {
      final playId = await db.into(db.schoolClasses).insert(
            SchoolClassesCompanion.insert(name: 'Play'),
          );
      await StudentsRepositoryImpl(db, documentsRoot: () async => temp)
          .saveStudent(Student(admissionNo: '900', name: 'Old', classId: playId));

      final result = await repo.importRows(const [
        ImportRow(key: 0, className: 'play', sectionName: 'A', name: 'Anfal', fatherName: 'Ehtisham'),
        ImportRow(key: 1, className: 'Play', sectionName: 'a', admissionNo: '826', name: 'Azham'),
        ImportRow(key: 2, className: 'Nursery', name: 'Saad', gender: 'female'),
      ]);
      expect(result, const ImportResult(studentsAdded: 3, classesAdded: 1, sectionsAdded: 1));

      final students = await StudentsRepositoryImpl(db, documentsRoot: () async => temp)
          .searchStudents();
      final byName = {for (final s in students) s.name: s};
      expect(byName['Anfal']!.admissionNo, '901');
      expect(byName['Anfal']!.classLabel, 'Play - A');
      expect(byName['Anfal']!.fatherName, 'Ehtisham');
      expect(byName['Azham']!.admissionNo, '826');
      expect(byName['Azham']!.sectionId, byName['Anfal']!.sectionId);
      expect(byName['Saad']!.classLabel, 'Nursery');
      expect(byName['Saad']!.admissionNo, '902');
      expect(byName['Saad']!.gender, 'female');
      expect(byName['Saad']!.isActive, isTrue);
    });

    test('saves nothing when a row has a problem', () async {
      await expectLater(
        repo.importRows(const [
          ImportRow(key: 0, className: 'One', name: 'Ali'),
          ImportRow(key: 1, className: 'One', name: ''),
        ]),
        throwsA(isA<ImportException>()),
      );
      expect(await db.select(db.students).get(), isEmpty);
      expect(await db.select(db.schoolClasses).get(), isEmpty);
    });

    test('cubit: load file, edit, fix problems, then save', () async {
      final cubit = StudentImportCubit(repo);
      addTearDown(cubit.close);
      await cubit.loadFile(await csvFile(
        'Class,Section,Admission No,Student Name,Father Name\n'
        'Play,A,826,Anfal,Ehtisham\n'
        'Play,A,826,Azham,Safiullah\n'
        'Play,A,,Ishraq,\n',
      ));
      expect(cubit.state.status, StudentImportStatus.success);
      expect(cubit.state.fileName, 'students.csv');
      expect(cubit.state.rows, hasLength(3));
      expect(cubit.state.problems.keys, [0, 1]);
      expect(cubit.state.newClasses, ['Play']);

      await cubit.save();
      expect(cubit.state.saveError, contains('2 rows'));
      expect(cubit.state.onlyProblems, isTrue);
      expect(cubit.state.visibleRows.map((r) => r.key), [0, 1]);

      cubit.updateField(1, ImportField.admissionNo, '831');
      expect(cubit.state.problems, isEmpty);
      // Fixed rows stay on screen while "only problems" is on.
      expect(cubit.state.visibleRows, hasLength(2));

      cubit.updateField(2, ImportField.name, 'Ishraq Ali');
      cubit.showOnlyProblems(false);
      cubit.search('ishraq');
      expect(cubit.state.visibleRows.single.name, 'Ishraq Ali');

      await cubit.save();
      expect(cubit.state.result?.studentsAdded, 3);
      expect(cubit.state.canSave, isFalse);
      final saved = await db.select(db.students).get();
      expect(saved.map((s) => s.admissionNo), containsAll(['826', '831', '832']));
    });

    test('cubit: add and remove rows', () async {
      final cubit = StudentImportCubit(repo);
      addTearDown(cubit.close);
      await cubit.loadFile(await csvFile('Class,Section,Student Name\nOne,B,Sudais\n'));
      cubit.search('xyz');
      cubit.addRow();
      expect(cubit.state.query, '');
      expect(cubit.state.rows.last.className, 'One');
      expect(cubit.state.rows.last.sectionName, 'B');
      expect(cubit.state.problems.keys, [cubit.state.rows.last.key]);

      cubit.removeRow(cubit.state.rows.last.key);
      expect(cubit.state.rows, hasLength(1));
      expect(cubit.state.problems, isEmpty);
    });

    test('cubit: shows a friendly error for a bad or missing file', () async {
      final cubit = StudentImportCubit(repo);
      addTearDown(cubit.close);
      await cubit.loadFile(await csvFile('Roll,Marks\n1,50\n'));
      expect(cubit.state.status, StudentImportStatus.failure);
      expect(cubit.state.errorMessage, contains('Student Name'));

      await cubit.loadFile('${temp.path}/missing.csv');
      expect(cubit.state.errorMessage, 'The file was not found.');
    });

    test('cubit: a student saved elsewhere meanwhile blocks the save', () async {
      final cubit = StudentImportCubit(repo);
      addTearDown(cubit.close);
      await cubit.loadFile(await csvFile('Class,Admission No,Student Name\nOne,5,Ali\n'));
      expect(cubit.state.problems, isEmpty);

      await StudentsRepositoryImpl(db, documentsRoot: () async => temp)
          .saveStudent(const Student(admissionNo: '5', name: 'Other'));
      await cubit.save();
      expect(cubit.state.result, isNull);
      expect(cubit.state.saveError, isNotNull);
      expect(cubit.state.problems[0]!.single, contains('already used'));
    });
  });
}
