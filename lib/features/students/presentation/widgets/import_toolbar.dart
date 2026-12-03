import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../cubit/student_import_cubit.dart';
import '../cubit/student_import_state.dart';

/// Search, "only rows with problems" switch and "Add Row" above the table.
class ImportToolbar extends StatefulWidget {
  const ImportToolbar({super.key, required this.state});

  final StudentImportState state;

  @override
  State<ImportToolbar> createState() => _ImportToolbarState();
}

class _ImportToolbarState extends State<ImportToolbar> {
  late final _search = TextEditingController(text: widget.state.query);

  @override
  void didUpdateWidget(ImportToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The list can clear the search itself (for example after "Add Row").
    if (_search.text != widget.state.query) _search.text = widget.state.query;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StudentImportCubit>();
    final state = widget.state;
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 340,
          child: TextField(
            controller: _search,
            onChanged: cubit.search,
            decoration: const InputDecoration(
              hintText: 'Search name, father, number or class',
              hintStyle: TextStyle(color: AppColors.textMuted),
              prefixIcon: Icon(Icons.search_rounded, color: AppColors.textMuted),
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: state.onlyProblems,
              onChanged: state.problems.isEmpty && !state.onlyProblems
                  ? null
                  : cubit.showOnlyProblems,
            ),
            const SizedBox(width: 8),
            const Text('Only rows with problems', style: TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Row'),
          onPressed: cubit.addRow,
        ),
      ],
    );
  }
}
