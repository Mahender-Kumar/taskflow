import 'package:flutter/material.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../domain/entities/project.dart';

/// Shows the create/edit project form. [onSubmit] receives the entered
/// name/description and should perform the create or update — the sheet
/// itself doesn't know which cubit is behind it, so it can be reused from
/// both the Project List and Project Details screens.
Future<void> showCreateEditProjectSheet(
  BuildContext context, {
  Project? existing,
  required Future<void> Function(String name, String description) onSubmit,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => CreateEditProjectSheet(existing: existing, onSubmit: onSubmit),
  );
}

class CreateEditProjectSheet extends StatefulWidget {
  const CreateEditProjectSheet({super.key, this.existing, required this.onSubmit});

  final Project? existing;
  final Future<void> Function(String name, String description) onSubmit;

  @override
  State<CreateEditProjectSheet> createState() => _CreateEditProjectSheetState();
}

class _CreateEditProjectSheetState extends State<CreateEditProjectSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.existing?.name);
  late final _descriptionController = TextEditingController(text: widget.existing?.description);
  bool _submitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      await widget.onSubmit(_nameController.text, _descriptionController.text);
      if (mounted) Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? 'Edit project' : 'New project',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Project name'),
              validator: (v) => Validators.requiredText(v, field: 'Project name'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              minLines: 2,
              maxLines: 4,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(_isEdit ? 'Save changes' : 'Create project'),
            ),
          ],
        ),
      ),
    );
  }
}
