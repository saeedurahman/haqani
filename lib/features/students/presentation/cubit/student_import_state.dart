import 'package:equatable/equatable.dart';

import '../../domain/student_import.dart';

enum StudentImportStatus { initial, loading, success, failure }

class StudentImportState extends Equatable {
  const StudentImportState({
    this.status = StudentImportStatus.initial,
    this.fileName = '',
    this.rows = const [],
    this.problems = const {},
    this.newClasses = const [],
    this.newSections = const [],
    this.query = '',
    this.onlyProblems = false,
    this.problemKeys = const {},
    this.isSaving = false,
    this.result,
    this.errorMessage,
    this.saveError,
  });

  /// `success` means a file is loaded and shown in the table.
  final StudentImportStatus status;
  final String fileName;
  final List<ImportRow> rows;

  /// Problems by [ImportRow.key].
  final Map<int, List<String>> problems;
  final List<String> newClasses;
  final List<String> newSections;
  final String query;
  final bool onlyProblems;

  /// Rows that had problems when "only problems" was turned on. They stay
  /// on screen after they are fixed, so a row does not vanish while typing.
  final Set<int> problemKeys;
  final bool isSaving;

  /// Set once the students are saved.
  final ImportResult? result;

  /// Why the file could not be loaded.
  final String? errorMessage;

  /// Why saving did not work. The table stays on screen.
  final String? saveError;

  /// Rows shown after search and the "only problems" switch.
  List<ImportRow> get visibleRows {
    final q = query.trim().toLowerCase();
    return [
      for (final r in rows)
        if ((!onlyProblems || problemKeys.contains(r.key)) &&
            (q.isEmpty ||
                r.name.toLowerCase().contains(q) ||
                r.fatherName.toLowerCase().contains(q) ||
                r.admissionNo.toLowerCase().contains(q) ||
                r.className.toLowerCase().contains(q)))
          r,
    ];
  }

  bool get canSave => rows.isNotEmpty && problems.isEmpty && !isSaving && result == null;

  StudentImportState copyWith({
    StudentImportStatus? status,
    String? fileName,
    List<ImportRow>? rows,
    Map<int, List<String>>? problems,
    List<String>? newClasses,
    List<String>? newSections,
    String? query,
    bool? onlyProblems,
    Set<int>? problemKeys,
    bool? isSaving,
    ImportResult? Function()? result,
    String? errorMessage,
    String? saveError,
  }) {
    return StudentImportState(
      status: status ?? this.status,
      fileName: fileName ?? this.fileName,
      rows: rows ?? this.rows,
      problems: problems ?? this.problems,
      newClasses: newClasses ?? this.newClasses,
      newSections: newSections ?? this.newSections,
      query: query ?? this.query,
      onlyProblems: onlyProblems ?? this.onlyProblems,
      problemKeys: problemKeys ?? this.problemKeys,
      isSaving: isSaving ?? this.isSaving,
      result: result == null ? this.result : result(),
      errorMessage: errorMessage,
      saveError: saveError,
    );
  }

  @override
  List<Object?> get props => [
        status,
        fileName,
        rows,
        problems,
        newClasses,
        newSections,
        query,
        onlyProblems,
        problemKeys,
        isSaving,
        result,
        errorMessage,
        saveError,
      ];
}
