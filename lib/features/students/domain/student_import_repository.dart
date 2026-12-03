import 'student_import.dart';

abstract class StudentImportRepository {
  /// Reads a CSV file. Throws [ImportException] when it cannot be used.
  Future<List<ImportRow>> readFile(String path);

  /// Admission numbers, students, classes and sections already in the app.
  Future<ImportContext> loadContext();

  /// Saves all rows in one go: makes missing classes and sections, gives
  /// the next free admission number to rows without one. If anything fails,
  /// nothing is saved. Throws [ImportException] when a row is not valid.
  Future<ImportResult> importRows(List<ImportRow> rows);
}
