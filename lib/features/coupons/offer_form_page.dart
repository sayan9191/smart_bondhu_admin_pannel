import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';

/// Add or edit one offer. Stays open with everything typed when saving fails.
class OfferFormPage extends StatefulWidget {
  const OfferFormPage({super.key, required this.api, this.offer});

  final AdminApi api;
  final Offer? offer;

  @override
  State<OfferFormPage> createState() => _OfferFormPageState();
}

class _OfferFormPageState extends State<OfferFormPage> {
  late final _code = TextEditingController(text: widget.offer?.code);
  late final _value = TextEditingController(text: _number(widget.offer?.value));
  late final _minimum = TextEditingController(text: _number(widget.offer?.minOrder));
  late final _maximum = TextEditingController(text: _number(widget.offer?.maxDiscount));
  late final _description = TextEditingController(text: widget.offer?.description);
  late bool _percent = widget.offer?.isPercent ?? false;
  late bool _active = widget.offer?.isActive ?? true;

  static String _number(double? n) => n == null ? '' : n.toStringAsFixed(n == n.roundToDouble() ? 0 : 2);

  static double? _parse(TextEditingController c) => double.tryParse(c.text.trim());

  @override
  void dispose() {
    for (final c in [_code, _value, _minimum, _maximum, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _optionalAmount(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = double.tryParse(v.trim());
    return n == null || n <= 0 ? 'Enter an amount, or leave it empty' : null;
  }

  Future<void> _save() => widget.api.saveOffer(
        id: widget.offer?.id,
        code: _code.text.trim().toUpperCase(),
        isPercent: _percent,
        value: _parse(_value)!,
        minOrder: _parse(_minimum),
        maxDiscount: _percent ? _parse(_maximum) : null,
        description: _description.text.trim(),
        isActive: _active,
      );

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    const number = TextInputType.numberWithOptions(decimal: true);
    return _FormScaffold(
      title: widget.offer == null ? 'Add offer' : 'Edit offer',
      onSave: _save,
      fields: [
        TextFormField(
          controller: _code,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]'))],
          maxLength: 20,
          decoration: const InputDecoration(labelText: 'Offer code', hintText: 'SAVE50', border: OutlineInputBorder()),
          validator: (v) => (v ?? '').trim().length < 2 ? 'Enter a code with at least 2 letters or numbers' : null,
        ),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('₹ off')),
            ButtonSegment(value: true, label: Text('% off')),
          ],
          selected: {_percent},
          onSelectionChanged: (s) => setState(() => _percent = s.first),
        ),
        TextFormField(
          controller: _value,
          keyboardType: number,
          inputFormatters: digits,
          decoration: InputDecoration(
            labelText: _percent ? 'Discount (%)' : 'Discount (₹)',
            border: const OutlineInputBorder(),
          ),
          validator: (v) {
            final n = double.tryParse((v ?? '').trim()) ?? 0;
            if (n <= 0) return 'Enter the discount';
            return _percent && n > 100 ? 'A percentage cannot be more than 100' : null;
          },
        ),
        if (_percent)
          TextFormField(
            controller: _maximum,
            keyboardType: number,
            inputFormatters: digits,
            decoration: const InputDecoration(
              labelText: 'Biggest discount in ₹ (optional)',
              border: OutlineInputBorder(),
            ),
            validator: _optionalAmount,
          ),
        TextFormField(
          controller: _minimum,
          keyboardType: number,
          inputFormatters: digits,
          decoration: const InputDecoration(
            labelText: 'Minimum order in ₹ (optional)',
            border: OutlineInputBorder(),
          ),
          validator: _optionalAmount,
        ),
        TextFormField(
          controller: _description,
          maxLines: 2,
          maxLength: 120,
          decoration: const InputDecoration(
            labelText: 'Short text for customers (optional)',
            hintText: 'For your first cleaning booking',
            border: OutlineInputBorder(),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show to customers'),
          subtitle: const Text('When off, the code is hidden and cannot be used'),
          value: _active,
          onChanged: (v) => setState(() => _active = v),
        ),
      ],
    );
  }
}

/// Add or edit one reward: a title and a line of text.
class RewardFormPage extends StatefulWidget {
  const RewardFormPage({super.key, this.reward, required this.onSave});

  final Reward? reward;
  final Future<void> Function(Reward reward) onSave;

  @override
  State<RewardFormPage> createState() => _RewardFormPageState();
}

class _RewardFormPageState extends State<RewardFormPage> {
  late final _title = TextEditingController(text: widget.reward?.title);
  late final _detail = TextEditingController(text: widget.reward?.detail);

  @override
  void dispose() {
    _title.dispose();
    _detail.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _FormScaffold(
      title: widget.reward == null ? 'Add reward' : 'Edit reward',
      onSave: () => widget.onSave(Reward(title: _title.text.trim(), detail: _detail.text.trim())),
      fields: [
        const Text(
          'Customers see this text only. The app does not count referrals or pay rewards by itself, '
          'so write how to claim it, for example "Call us after your friend books".',
        ),
        TextFormField(
          controller: _title,
          maxLength: 60,
          decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
          validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a title' : null,
        ),
        TextFormField(
          controller: _detail,
          maxLines: 3,
          maxLength: 200,
          decoration: const InputDecoration(labelText: 'How to get it', border: OutlineInputBorder()),
        ),
      ],
    );
  }
}

class _FormScaffold extends StatefulWidget {
  const _FormScaffold({required this.title, required this.fields, required this.onSave});

  final String title;
  final List<Widget> fields;
  final Future<void> Function() onSave;

  @override
  State<_FormScaffold> createState() => _FormScaffoldState();
}

class _FormScaffoldState extends State<_FormScaffold> {
  final _form = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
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
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final field in widget.fields) ...[field, const SizedBox(height: 16)],
              if (_error != null) ...[
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                const SizedBox(height: 16),
              ],
              FilledButton(
                onPressed: _saving ? null : _submit,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                child: Text(_saving ? 'Saving…' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
