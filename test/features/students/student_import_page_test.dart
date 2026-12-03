import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:haqani/core/database/app_database.dart';
import 'package:haqani/core/di/injection.dart';
import 'package:haqani/core/theme/app_theme.dart';
import 'package:haqani/features/students/domain/student_import.dart';
import 'package:haqani/features/students/presentation/pages/students_flow.dart';
import 'package:haqani/features/students/presentation/widgets/import_row_tile.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    configureDependencies(database: db);
  });

  tearDown(() async {
    await db.close();
    await GetIt.instance.reset();
  });

  void bigWindow(WidgetTester tester) {
    tester.view.physicalSize = const Size(1500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('Students page opens Import Students with the column guide', (tester) async {
    bigWindow(tester);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(body: StudentsFlow()),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Import from CSV').first);
    await tester.pumpAndSettle();

    expect(find.text('Import Students'), findsOneWidget);
    expect(find.text('Add many students from a CSV file'), findsOneWidget);
    expect(find.text('Student Name'), findsOneWidget);
    expect(find.text('Choose CSV File'), findsOneWidget);
    expect(find.text('Get Sample File'), findsOneWidget);
  });

  testWidgets('row tile reports edits, removal and shows problems', (tester) async {
    bigWindow(tester);
    final edits = <(ImportField, String)>[];
    var removed = false;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: ImportRowTile(
          number: 3,
          row: const ImportRow(key: 7, className: 'Play', sectionName: 'A', name: 'Anfl'),
          problems: const ['Admission no 826 is already used in the app'],
          onChanged: (f, v) => edits.add((f, v)),
          onRemove: () => removed = true,
        ),
      ),
    ));

    expect(find.text('Admission no 826 is already used in the app'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Anfl'), 'Anfal');
    expect(edits.last, (ImportField.name, 'Anfal'));

    await tester.tap(find.byTooltip('Remove this row'));
    expect(removed, isTrue);
  });
}
