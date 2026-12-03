import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/snack.dart';
import '../cubit/student_import_cubit.dart';
import '../cubit/student_import_state.dart';
import '../widgets/import_panels.dart';
import '../widgets/import_row_tile.dart';
import '../widgets/import_toolbar.dart';

/// Load students from a CSV file, check and fix them, then save them all.
class StudentImportPage extends StatelessWidget {
  const StudentImportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<StudentImportCubit>(),
      child: const _ImportView(),
    );
  }
}

class _ImportView extends StatelessWidget {
  const _ImportView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<StudentImportCubit, StudentImportState>(
      listenWhen: (a, b) =>
          (b.saveError != null && a.saveError != b.saveError) || a.result != b.result,
      listener: (context, state) {
        if (state.result != null) {
          Snack.success(context, '${state.result!.studentsAdded} students added.');
        } else if (state.saveError != null) {
          Snack.error(context, state.saveError!);
        }
      },
      builder: (context, state) {
        final unsaved = state.rows.isNotEmpty && state.result == null;
        return PopScope(
          canPop: !unsaved,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final navigator = Navigator.of(context);
            final leave = await ConfirmDialog.show(
              context,
              title: 'Leave without saving?',
              message: 'The students in this list are not saved yet. '
                  'Your changes will be lost.',
              confirmLabel: 'Leave',
            );
            if (leave) navigator.pop();
          },
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              title: const Text('Import Students'),
              actions: [
                if (unsaved)
                  Padding(
                    padding: const EdgeInsets.only(right: 24),
                    child: TextButton.icon(
                      icon: const Icon(Icons.folder_open_rounded),
                      label: const Text('Choose another file'),
                      onPressed: () => _chooseFile(context, confirm: true),
                    ),
                  ),
              ],
            ),
            body: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.pagePadding,
                8,
                AppConstants.pagePadding,
                AppConstants.pagePadding,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
                  child: _Body(state: state),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.state});

  final StudentImportState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StudentImportCubit>();
    switch (state.status) {
      case StudentImportStatus.initial:
        return ImportIntro(
          onChoose: () => _chooseFile(context),
          onSample: () => _saveSample(context),
        );
      case StudentImportStatus.loading:
        return const LoadingView();
      case StudentImportStatus.failure:
        return ErrorView(message: state.errorMessage, onRetry: () => _chooseFile(context));
      case StudentImportStatus.success:
        if (state.result != null) {
          return ImportDone(
            result: state.result!,
            onClose: () => Navigator.of(context).pop(),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ImportSummary(
              fileName: state.fileName,
              total: state.rows.length,
              problemCount: state.problems.length,
              newClasses: state.newClasses,
              newSections: state.newSections,
            ),
            const SizedBox(height: 16),
            ImportToolbar(state: state),
            const SizedBox(height: 8),
            const ImportTableHeader(),
            Expanded(child: _Rows(state: state)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    state.problems.isEmpty
                        ? 'Everything looks good. Check the names once more, then save.'
                        : 'Fix the rows in red before saving.',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
                AppButton(
                  label: 'Save ${state.rows.length} Students',
                  icon: Icons.save_rounded,
                  isLoading: state.isSaving,
                  onPressed: state.rows.isEmpty || state.isSaving ? null : cubit.save,
                ),
              ],
            ),
          ],
        );
    }
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.state});

  final StudentImportState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StudentImportCubit>();
    final rows = state.visibleRows;
    if (rows.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: state.rows.isEmpty ? 'The list is empty' : 'No rows found',
        message: state.rows.isEmpty
            ? 'Use "Add Row" or choose another file.'
            : 'Try a different name, or turn off "Only rows with problems".',
      );
    }
    final numbers = {for (var i = 0; i < state.rows.length; i++) state.rows[i].key: i + 1};
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final row = rows[i];
        return ImportRowTile(
          key: ValueKey('import-row-${row.key}'),
          number: numbers[row.key]!,
          row: row,
          problems: state.problems[row.key] ?? const [],
          onChanged: (field, value) => cubit.updateField(row.key, field, value),
          onRemove: () => cubit.removeRow(row.key),
        );
      },
    );
  }
}

Future<void> _chooseFile(BuildContext context, {bool confirm = false}) async {
  final cubit = context.read<StudentImportCubit>();
  if (confirm) {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Choose another file?',
      message: 'The students in this list are not saved. Your changes will be lost.',
      confirmLabel: 'Choose File',
    );
    if (!ok) return;
  }
  final picked = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['csv'],
    dialogTitle: 'Choose the student list (CSV)',
  );
  final path = picked?.path;
  if (path != null) await cubit.loadFile(path);
}

Future<void> _saveSample(BuildContext context) async {
  final bytes = context.read<StudentImportCubit>().sampleFile();
  try {
    final saved = await FilePicker.saveFile(
      fileName: 'students_sample.csv',
      bytes: bytes,
      mimeType: 'text/csv',
      dialogTitle: 'Save the sample file',
      type: FileType.custom,
      allowedExtensions: const ['csv'],
    );
    if (saved != null && context.mounted) Snack.success(context, 'Sample file saved.');
  } catch (_) {
    if (context.mounted) Snack.error(context, 'The file could not be saved. Please try again.');
  }
}
