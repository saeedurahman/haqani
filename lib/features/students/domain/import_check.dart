import '../../../core/utils/validators.dart';
import 'student_import.dart';

/// Finds problems in import rows before anything is saved.
class ImportCheck {
  const ImportCheck._();

  /// Problems of each row, by [ImportRow.key]. Rows without problems are left out.
  static Map<int, List<String>> problems(List<ImportRow> rows, ImportContext app) {
    final noCount = <String, int>{};
    final childCount = <String, int>{};
    for (final r in rows) {
      final no = r.admissionNo.trim();
      if (no.isNotEmpty) noCount[no] = (noCount[no] ?? 0) + 1;
      final child = '${studentKey(r.name, r.fatherName)}|${importNameKey(r.className)}';
      childCount[child] = (childCount[child] ?? 0) + 1;
    }

    final result = <int, List<String>>{};
    for (final r in rows) {
      final list = <String>[];
      final no = r.admissionNo.trim();
      if (r.name.trim().isEmpty) list.add('Student name is missing');
      if (r.className.trim().isEmpty) list.add('Class is missing');
      if (no.isNotEmpty && app.admissionNos.contains(no)) {
        list.add('Admission no $no is already used in the app');
      } else if (no.isNotEmpty && (noCount[no] ?? 0) > 1) {
        list.add('Admission no $no is used more than once in this list');
      }
      if (r.name.trim().isNotEmpty) {
        if (app.studentKeys.contains(studentKey(r.name, r.fatherName))) {
          list.add('This student is already in the app (same name and father name)');
        } else if ((childCount['${studentKey(r.name, r.fatherName)}|'
                    '${importNameKey(r.className)}'] ??
                0) >
            1) {
          list.add('This student is written twice in this class');
        }
      }
      final phone = Validators.phone(r.phone);
      if (phone != null) list.add('Phone: $phone');
      if (list.isNotEmpty) result[r.key] = list;
    }
    return result;
  }

  /// Class names that are not in the app yet, as first written in the list.
  static List<String> newClasses(List<ImportRow> rows, ImportContext app) {
    final seen = <String>{};
    final result = <String>[];
    for (final r in rows) {
      final key = importNameKey(r.className);
      if (key.isEmpty || app.classNames.contains(key) || !seen.add(key)) continue;
      result.add(r.className.trim());
    }
    return result;
  }

  /// "Class - Section" names that are not in the app yet.
  static List<String> newSections(List<ImportRow> rows, ImportContext app) {
    final seen = <String>{};
    final result = <String>[];
    for (final r in rows) {
      final c = importNameKey(r.className);
      final s = importNameKey(r.sectionName);
      if (c.isEmpty || s.isEmpty) continue;
      final key = '$c|$s';
      if (app.sectionNames.contains(key) || !seen.add(key)) continue;
      result.add('${r.className.trim()} - ${r.sectionName.trim()}');
    }
    return result;
  }
}
