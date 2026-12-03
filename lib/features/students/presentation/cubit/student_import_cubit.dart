import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import '../../../../core/constants/app_strings.dart';
import '../../domain/import_check.dart';
import '../../domain/student_csv.dart';
import '../../domain/student_import.dart';
import '../../domain/student_import_repository.dart';
import 'student_import_state.dart';

class StudentImportCubit extends Cubit<StudentImportState> {
  StudentImportCubit(this._repository) : super(const StudentImportState());

  final StudentImportRepository _repository;
  ImportContext _context = const ImportContext();
  int _nextKey = 0;

  Future<void> loadFile(String path) async {
    emit(state.copyWith(status: StudentImportStatus.loading));
    try {
      final rows = await _repository.readFile(path);
      _context = await _repository.loadContext();
      _nextKey = rows.length;
      emit(_checked(
        state.copyWith(
          status: StudentImportStatus.success,
          fileName: p.basename(path),
          rows: rows,
          query: '',
          onlyProblems: false,
          isSaving: false,
          result: () => null,
        ),
      ));
    } on ImportException catch (e) {
      emit(state.copyWith(status: StudentImportStatus.failure, errorMessage: e.message));
    } catch (_) {
      emit(state.copyWith(
        status: StudentImportStatus.failure,
        errorMessage: 'The file could not be read. Please choose a CSV file.',
      ));
    }
  }

  void updateField(int key, ImportField field, String value) {
    if (state.result != null) return;
    final rows = [
      for (final r in state.rows) r.key == key ? r.copyWithField(field, value) : r,
    ];
    emit(_checked(state.copyWith(rows: rows)));
  }

  void removeRow(int key) {
    if (state.result != null) return;
    emit(_checked(state.copyWith(rows: [for (final r in state.rows) if (r.key != key) r])));
  }

  /// Adds an empty row at the end, for a child missing from the file.
  void addRow() {
    if (state.result != null) return;
    final last = state.rows.isEmpty ? null : state.rows.last;
    final row = ImportRow(
      key: _nextKey++,
      className: last?.className ?? '',
      sectionName: last?.sectionName ?? '',
    );
    emit(_checked(state.copyWith(rows: [...state.rows, row], query: '', onlyProblems: false)));
  }

  /// Empty file with the column titles, for the "Get Sample File" button.
  Uint8List sampleFile() => StudentCsv.sampleBytes();

  void search(String query) => emit(state.copyWith(query: query));

  void showOnlyProblems(bool value) => emit(state.copyWith(
        onlyProblems: value,
        problemKeys: value ? state.problems.keys.toSet() : const {},
      ));

  Future<void> save() async {
    if (state.rows.isEmpty || state.isSaving || state.result != null) return;
    if (state.problems.isNotEmpty) {
      emit(state.copyWith(
        onlyProblems: true,
        problemKeys: state.problems.keys.toSet(),
        query: '',
        saveError: '${state.problems.length} rows have problems. Fix them first.',
      ));
      return;
    }
    emit(state.copyWith(isSaving: true));
    try {
      final result = await _repository.importRows(state.rows);
      emit(state.copyWith(isSaving: false, result: () => result));
    } on ImportException catch (e) {
      await _recheck();
      emit(state.copyWith(isSaving: false, saveError: e.message));
    } catch (_) {
      emit(state.copyWith(
        isSaving: false,
        saveError: 'Nothing was saved. ${AppStrings.somethingWentWrong}',
      ));
    }
  }

  /// Reads the app data again, in case it changed while the list was open.
  Future<void> _recheck() async {
    try {
      _context = await _repository.loadContext();
      emit(_checked(state));
    } catch (_) {
      // Keep the last check; the save error is shown anyway.
    }
  }

  StudentImportState _checked(StudentImportState s) => s.copyWith(
        problems: ImportCheck.problems(s.rows, _context),
        newClasses: ImportCheck.newClasses(s.rows, _context),
        newSections: ImportCheck.newSections(s.rows, _context),
        errorMessage: s.errorMessage,
        saveError: s.saveError,
      );
}
