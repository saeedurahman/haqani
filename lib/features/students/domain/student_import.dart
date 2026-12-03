import 'package:equatable/equatable.dart';

/// Which value of an import row the user is changing.
enum ImportField { className, sectionName, admissionNo, name, fatherName, gender, phone }

/// One student read from a CSV file. The user can change it before saving.
class ImportRow extends Equatable {
  const ImportRow({
    required this.key,
    this.className = '',
    this.sectionName = '',
    this.admissionNo = '',
    this.name = '',
    this.fatherName = '',
    this.gender = 'male',
    this.phone = '',
  });

  /// Stays the same while the row is edited, so the screen can track it.
  final int key;
  final String className;
  final String sectionName;

  /// Empty means the app gives the next free number.
  final String admissionNo;
  final String name;
  final String fatherName;

  /// `male` or `female`.
  final String gender;
  final String phone;

  String valueOf(ImportField field) => switch (field) {
        ImportField.className => className,
        ImportField.sectionName => sectionName,
        ImportField.admissionNo => admissionNo,
        ImportField.name => name,
        ImportField.fatherName => fatherName,
        ImportField.gender => gender,
        ImportField.phone => phone,
      };

  ImportRow copyWithField(ImportField field, String value) => ImportRow(
        key: key,
        className: field == ImportField.className ? value : className,
        sectionName: field == ImportField.sectionName ? value : sectionName,
        admissionNo: field == ImportField.admissionNo ? value : admissionNo,
        name: field == ImportField.name ? value : name,
        fatherName: field == ImportField.fatherName ? value : fatherName,
        gender: field == ImportField.gender ? value : gender,
        phone: field == ImportField.phone ? value : phone,
      );

  @override
  List<Object?> get props =>
      [key, className, sectionName, admissionNo, name, fatherName, gender, phone];
}

/// What the app already holds, used to find problems before saving.
class ImportContext extends Equatable {
  const ImportContext({
    this.admissionNos = const {},
    this.studentKeys = const {},
    this.classNames = const {},
    this.sectionNames = const {},
  });

  final Set<String> admissionNos;

  /// [studentKey] of every student already saved.
  final Set<String> studentKeys;

  /// Lower case class names.
  final Set<String> classNames;

  /// Lower case "class|section" names.
  final Set<String> sectionNames;

  @override
  List<Object?> get props => [admissionNos, studentKeys, classNames, sectionNames];
}

/// Same name and father name (any letter case or spacing) means same child.
String studentKey(String name, String fatherName) =>
    '${_clean(name)}|${_clean(fatherName)}';

String _clean(String text) => text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Lower case and single spaces, used to match class and section names.
String importNameKey(String text) => _clean(text);

class ImportResult extends Equatable {
  const ImportResult({
    required this.studentsAdded,
    required this.classesAdded,
    required this.sectionsAdded,
  });

  final int studentsAdded;
  final int classesAdded;
  final int sectionsAdded;

  @override
  List<Object?> get props => [studentsAdded, classesAdded, sectionsAdded];
}

/// The file could not be read as a student list.
class ImportException implements Exception {
  const ImportException(this.message);

  final String message;

  @override
  String toString() => message;
}
