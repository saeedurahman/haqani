import 'dart:convert';
import 'dart:typed_data';

import 'student_import.dart';

/// Reads and writes the student list CSV file used by "Import Students".
class StudentCsv {
  const StudentCsv._();

  /// Column titles of the sample file, in order.
  static const headers = [
    'Class',
    'Section',
    'Admission No',
    'Student Name',
    'Father Name',
    'Gender',
    'Phone',
  ];

  /// Other titles people may type for the same column.
  static const _aliases = <ImportField, List<String>>{
    ImportField.className: ['class', 'class name', 'grade'],
    ImportField.sectionName: ['section', 'section name'],
    ImportField.admissionNo: [
      'admission no',
      'admission number',
      'ad no',
      'ad register no',
      'adm no',
      'gr no',
    ],
    ImportField.name: ['student name', 'name', "student's name"],
    ImportField.fatherName: ['father name', "father's name", 'father'],
    ImportField.gender: ['gender', 'sex', 'boy/girl'],
    ImportField.phone: ['phone', 'phone no', 'mobile', 'contact', 'whatsapp'],
  };

  /// Sample file with only the column titles. UTF-8 with a byte order mark,
  /// so Excel shows Urdu names correctly.
  static Uint8List sampleBytes() =>
      Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('${headers.join(',')}\r\n')]);

  /// Turns file bytes into rows. Throws [ImportException] when the file has
  /// no usable heading row or no students.
  static List<ImportRow> parse(List<int> bytes) {
    final lines = _split(_decode(bytes));
    final headerIndex = lines.indexWhere((l) => l.any((c) => c.trim().isNotEmpty));
    if (headerIndex < 0) throw const ImportException('The file is empty.');

    final columns = _columns(lines[headerIndex]);
    if (!columns.containsKey(ImportField.name)) {
      throw const ImportException(
        'A "Student Name" column was not found. Use the sample file as a guide.',
      );
    }

    final rows = <ImportRow>[];
    for (final line in lines.skip(headerIndex + 1)) {
      if (line.every((c) => c.trim().isEmpty)) continue;
      String cell(ImportField f) {
        final i = columns[f];
        return i == null || i >= line.length ? '' : line[i].trim();
      }

      rows.add(ImportRow(
        key: rows.length,
        className: cell(ImportField.className),
        sectionName: cell(ImportField.sectionName),
        admissionNo: cell(ImportField.admissionNo),
        name: cell(ImportField.name),
        fatherName: cell(ImportField.fatherName),
        gender: readGender(cell(ImportField.gender)),
        phone: cell(ImportField.phone),
      ));
    }
    if (rows.isEmpty) throw const ImportException('No students were found in the file.');
    return rows;
  }

  /// "F", "Female", "Girl" -> female. Everything else -> male.
  static String readGender(String text) {
    final t = text.trim().toLowerCase();
    return t.startsWith('f') || t.startsWith('g') ? 'female' : 'male';
  }

  static Map<ImportField, int> _columns(List<String> header) {
    final result = <ImportField, int>{};
    for (var i = 0; i < header.length; i++) {
      final title = importNameKey(header[i].replaceAll('.', ''));
      for (final entry in _aliases.entries) {
        if (!result.containsKey(entry.key) && entry.value.contains(title)) {
          result[entry.key] = i;
        }
      }
    }
    return result;
  }

  /// UTF-8 (with or without byte order mark). Files saved by old Excel
  /// versions are read as Latin-1 so English names still work.
  static String _decode(List<int> bytes) {
    var data = bytes;
    if (data.length >= 3 && data[0] == 0xEF && data[1] == 0xBB && data[2] == 0xBF) {
      data = data.sublist(3);
    }
    try {
      return utf8.decode(data);
    } on FormatException {
      return latin1.decode(data);
    }
  }

  /// Splits CSV text into lines of cells. Handles quoted cells, commas and
  /// line breaks inside quotes, and files that use ";" or tabs instead of ",".
  static List<List<String>> _split(String text) {
    final firstLine = text.split('\n').first;
    final delimiter = [',', ';', '\t'].reduce(
      (a, b) => b.allMatches(firstLine).length > a.allMatches(firstLine).length ? b : a,
    );

    final lines = <List<String>>[];
    var line = <String>[];
    final cell = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          cell.write(ch);
        }
      } else if (ch == '"') {
        inQuotes = true;
      } else if (ch == delimiter) {
        line.add(cell.toString());
        cell.clear();
      } else if (ch == '\n' || ch == '\r') {
        if (ch == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        line.add(cell.toString());
        cell.clear();
        lines.add(line);
        line = <String>[];
      } else {
        cell.write(ch);
      }
    }
    if (cell.isNotEmpty || line.isNotEmpty) {
      line.add(cell.toString());
      lines.add(line);
    }
    return lines;
  }
}
