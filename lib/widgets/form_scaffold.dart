import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';

/// A form page that stays open with everything typed when saving fails.
class FormScaffold extends StatefulWidget {
  const FormScaffold({
    super.key,
    required this.title,
    required this.fields,
    required this.onSave,
    this.canSave = true,
    this.saveLabel = 'Save',
    this.busyLabel = 'Saving…',
    this.confirm,
  });

  final String title;
  final List<Widget> fields;
  final Future<void> Function() onSave;

  /// Asked before saving; the form stays open when the answer is false.
  final Future<bool> Function()? confirm;
  final String saveLabel;
  final String busyLabel;

  /// False while something the form needs is still loading.
  final bool canSave;

  @override
  State<FormScaffold> createState() => _FormScaffoldState();
}

class _FormScaffoldState extends State<FormScaffold> {
  final _form = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (widget.confirm != null && !await widget.confirm!() || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = AppErrorMapper.message(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Form(
          key: _form,
          // Not a ListView: fields scrolled out of sight must be checked too.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final field in widget.fields) ...[field, const SizedBox(height: 16)],
                if (_error != null) ...[
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  const SizedBox(height: 16),
                ],
                FilledButton(
                  onPressed: _saving || !widget.canSave ? null : _submit,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  child: Text(_saving ? widget.busyLabel : widget.saveLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
