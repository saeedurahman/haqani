import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/student_csv.dart';
import '../../domain/student_import.dart';

/// Shown before a file is chosen: what the file must look like.
class ImportIntro extends StatelessWidget {
  const ImportIntro({super.key, required this.onChoose, required this.onSample});

  final VoidCallback onChoose;
  final VoidCallback onSample;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textMuted);
    return SingleChildScrollView(
      child: SectionCard(
        title: 'Add many students from a CSV file',
        icon: Icons.upload_file_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Make the list in Excel and save it as "CSV UTF-8". '
              'The first row must have these column titles:',
              style: muted,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final h in StudentCsv.headers)
                  Chip(
                    label: Text(h),
                    backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                    side: BorderSide.none,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              '• Student Name and Class are required. Other columns can be empty.\n'
              '• Empty Admission No: the app gives the next free number.\n'
              '• New classes and sections are made for you.\n'
              '• Gender: write Boy/Girl or M/F.\n'
              '• You can fix spellings on the next screen before saving.',
              style: muted?.copyWith(height: 1.7),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                AppButton(
                  label: 'Choose CSV File',
                  icon: Icons.folder_open_rounded,
                  onPressed: onChoose,
                ),
                AppButton(
                  label: 'Get Sample File',
                  icon: Icons.download_rounded,
                  style: AppButtonStyle.secondary,
                  onPressed: onSample,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Counts at the top of the table: students, problems and new classes.
class ImportSummary extends StatelessWidget {
  const ImportSummary({
    super.key,
    required this.fileName,
    required this.total,
    required this.problemCount,
    required this.newClasses,
    required this.newSections,
  });

  final String fileName;
  final int total;
  final int problemCount;
  final List<String> newClasses;
  final List<String> newSections;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _Pill(icon: Icons.description_outlined, text: fileName, color: AppColors.textMuted),
        _Pill(icon: Icons.people_alt_rounded, text: '$total students', color: AppColors.primary),
        _Pill(
          icon: problemCount == 0 ? Icons.check_circle_rounded : Icons.error_rounded,
          text: problemCount == 0 ? 'No problems' : '$problemCount rows need fixing',
          color: problemCount == 0 ? AppColors.success : AppColors.danger,
        ),
        if (newClasses.isNotEmpty)
          _Pill(
            icon: Icons.add_box_outlined,
            text: 'New classes: ${newClasses.join(', ')}',
            color: AppColors.info,
          ),
        if (newSections.isNotEmpty)
          _Pill(
            icon: Icons.add_box_outlined,
            text: '${newSections.length} new sections',
            color: AppColors.info,
            tooltip: newSections.join('\n'),
          ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text, required this.color, this.tooltip});

  final IconData icon;
  final String text;
  final Color color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    return tooltip == null ? pill : Tooltip(message: tooltip!, child: pill);
  }
}

/// Shown after saving.
class ImportDone extends StatelessWidget {
  const ImportDone({super.key, required this.result, required this.onClose});

  final ImportResult result;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final made = [
      if (result.classesAdded > 0) '${result.classesAdded} new classes',
      if (result.sectionsAdded > 0) '${result.sectionsAdded} new sections',
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 88),
            const SizedBox(height: 18),
            Text(
              '${result.studentsAdded} students added',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            if (made.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Also made: ${made.join(' and ')}.',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 15),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 28),
            AppButton(
              label: 'Back to Students',
              icon: Icons.arrow_back_rounded,
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}
