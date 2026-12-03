import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/student_import.dart';

const _gap = SizedBox(width: 8);
const _numberWidth = 44.0;
const _classWidth = 110.0;
const _sectionWidth = 76.0;
const _admissionWidth = 92.0;
const _genderWidth = 96.0;
const _phoneWidth = 136.0;
const _removeWidth = 40.0;

/// Column titles above the import table.
class ImportTableHeader extends StatelessWidget {
  const ImportTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    Widget title(String text) => Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(width: _numberWidth, child: title('#')),
          SizedBox(width: _classWidth, child: title('Class *')),
          _gap,
          SizedBox(width: _sectionWidth, child: title('Section')),
          _gap,
          SizedBox(width: _admissionWidth, child: title('Adm. No')),
          _gap,
          Expanded(child: title('Student Name *')),
          _gap,
          Expanded(child: title('Father Name')),
          _gap,
          SizedBox(width: _genderWidth, child: title('Boy / Girl')),
          _gap,
          SizedBox(width: _phoneWidth, child: title('Phone')),
          const SizedBox(width: _removeWidth),
        ],
      ),
    );
  }
}

/// One editable student row of the import table.
class ImportRowTile extends StatelessWidget {
  const ImportRowTile({
    super.key,
    required this.number,
    required this.row,
    required this.problems,
    required this.onChanged,
    required this.onRemove,
  });

  final int number;
  final ImportRow row;
  final List<String> problems;
  final void Function(ImportField field, String value) onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final hasProblems = problems.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasProblems ? AppColors.danger.withValues(alpha: 0.05) : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasProblems ? AppColors.danger.withValues(alpha: 0.4) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: _numberWidth,
                child: Text(
                  '$number',
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textMuted),
                ),
              ),
              _cell(ImportField.className, width: _classWidth),
              _gap,
              _cell(ImportField.sectionName, width: _sectionWidth),
              _gap,
              _cell(ImportField.admissionNo, width: _admissionWidth, hint: 'Auto'),
              _gap,
              Expanded(child: _cell(ImportField.name)),
              _gap,
              Expanded(child: _cell(ImportField.fatherName)),
              _gap,
              SizedBox(width: _genderWidth, child: _genderBox()),
              _gap,
              _cell(ImportField.phone, width: _phoneWidth, hint: '03xx-xxxxxxx'),
              SizedBox(
                width: _removeWidth,
                child: IconButton(
                  tooltip: 'Remove this row',
                  icon: const Icon(Icons.close_rounded, color: AppColors.danger),
                  onPressed: onRemove,
                ),
              ),
            ],
          ),
          if (hasProblems)
            Padding(
              padding: const EdgeInsets.only(left: _numberWidth, top: 8),
              child: Text(
                problems.join('  •  '),
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(ImportField field, {double? width, String? hint}) {
    final box = TextFormField(
      key: ValueKey('import-${row.key}-${field.name}'),
      initialValue: row.valueOf(field),
      onChanged: (value) => onChanged(field, value),
      style: const TextStyle(fontSize: 14),
      decoration: _decoration(hint),
    );
    return width == null ? box : SizedBox(width: width, child: box);
  }

  Widget _genderBox() {
    return DropdownButtonFormField<String>(
      key: ValueKey('import-${row.key}-gender'),
      initialValue: row.gender,
      isExpanded: true,
      decoration: _decoration(null),
      style: const TextStyle(fontSize: 14, color: AppColors.textDark),
      items: const [
        DropdownMenuItem(value: 'male', child: Text('Boy')),
        DropdownMenuItem(value: 'female', child: Text('Girl')),
      ],
      onChanged: (value) {
        if (value != null) onChanged(ImportField.gender, value);
      },
    );
  }

  static InputDecoration _decoration(String? hint) => InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      );
}
