import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/widgets/form_scaffold.dart';

enum CatalogKind {
  category('categories', 'category'),
  group('sub-categories', 'sub-category'),
  service('services', 'service');

  const CatalogKind(this.path, this.label);

  final String path;
  final String label;
}

/// Add or edit a category, sub-category or service, in English and Bengali.
class CatalogFormPage extends StatefulWidget {
  const CatalogFormPage({
    super.key,
    required this.api,
    required this.kind,
    this.id,
    this.parentId,
    this.parentName,
    this.name,
    this.nameBn,
    this.description,
    this.descriptionBn,
    this.imageUrl,
    this.price = 299,
    this.minutes = 60,
    this.maxQuantity = 10,
    this.priceIsStarting = false,
    this.canLimitWorkers = false,
    this.canTranslate = true,
  });

  final AdminApi api;
  final CatalogKind kind;

  /// Null when adding.
  final String? id;
  final String? parentId;
  final String? parentName;
  final String? name;
  final String? nameBn;
  final String? description;
  final String? descriptionBn;
  final String? imageUrl;
  final double price;
  final int minutes;
  final int maxQuantity;
  final bool priceIsStarting;
  final bool canLimitWorkers;
  final bool canTranslate;

  @override
  State<CatalogFormPage> createState() => _CatalogFormPageState();
}

class _CatalogFormPageState extends State<CatalogFormPage> {
  late final _name = TextEditingController(text: widget.name);
  late final _nameBn = TextEditingController(text: widget.nameBn);
  late final _description = TextEditingController(text: widget.description);
  late final _descriptionBn = TextEditingController(text: widget.descriptionBn);
  late final _price = TextEditingController(
    text: widget.price.toStringAsFixed(widget.price == widget.price.roundToDouble() ? 0 : 2),
  );
  late final _minutes = TextEditingController(text: '${widget.minutes}');
  late final _quantity = TextEditingController(text: '${widget.maxQuantity}');
  late bool _isStarting = widget.priceIsStarting;
  late String? _imageUrl = widget.imageUrl;
  bool _uploading = false;
  String? _uploadError;

  bool get _isNew => widget.id == null;
  bool get _isService => widget.kind == CatalogKind.service;

  @override
  void dispose() {
    for (final c in [_name, _nameBn, _description, _descriptionBn, _price, _minutes, _quantity]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _slug(String value) =>
      value.toLowerCase().trim().replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

  Future<void> _save() {
    final description = _description.text.trim();
    return widget.api.saveCatalogItem(widget.kind.path, widget.id, {
      'name': _name.text.trim(),
      if (_isNew) 'slug': _slug(_name.text),
      if (_isNew && widget.kind == CatalogKind.group) 'category_id': widget.parentId,
      if (_isNew && _isService) 'sub_category_id': widget.parentId,
      if (widget.kind != CatalogKind.group) 'description': description,
      if (widget.canTranslate) ...{
        'name_bn': _nameBn.text.trim(),
        if (widget.kind != CatalogKind.group) 'description_bn': _descriptionBn.text.trim(),
      },
      if (_isService) ...{
        'base_price': double.parse(_price.text.trim()),
        'duration_minutes': int.parse(_minutes.text.trim()),
        if (widget.canLimitWorkers) ...{
          'max_quantity': int.parse(_quantity.text.trim()),
          'price_is_starting': _isStarting,
        },
      },
      if (_imageUrl != null && _imageUrl != widget.imageUrl) 'image_url': _imageUrl,
    });
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 2000);
    if (picked == null || !mounted) return;
    setState(() {
      _uploading = true;
      _uploadError = null;
    });
    try {
      final url = await widget.api.uploadCatalogImage(picked.path);
      if (mounted) setState(() => _imageUrl = url);
    } catch (e) {
      if (mounted) setState(() => _uploadError = AppErrorMapper.message(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  static final _bengali = RegExp('[\u0980-\u09FF]');

  String? _checkBengali(String? value, {required bool required}) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return required ? 'Enter the Bengali name' : null;
    return _bengali.hasMatch(text) ? null : 'Write this in Bengali letters';
  }

  String? Function(String?) _whole(int min, int max) => (value) {
    final number = int.tryParse((value ?? '').trim());
    return number == null || number < min || number > max ? 'Enter a number from $min to $max' : null;
  };

  @override
  Widget build(BuildContext context) {
    final label = widget.kind.label;
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return FormScaffold(
      title: _isNew ? 'Add $label' : 'Edit $label',
      canSave: !_uploading,
      onSave: _save,
      fields: [
        if (widget.parentName != null) Text('In ${widget.parentName}'),
        TextFormField(
          key: const Key('name_en'),
          controller: _name,
          textCapitalization: TextCapitalization.words,
          maxLength: _isService ? 150 : 100,
          decoration: const InputDecoration(labelText: 'Name in English', border: OutlineInputBorder()),
          validator: (v) => _slug(v ?? '').isEmpty ? 'Enter the English name' : null,
        ),
        if (widget.canTranslate)
          TextFormField(
            key: const Key('name_bn'),
            controller: _nameBn,
            maxLength: _isService ? 150 : 100,
            decoration: const InputDecoration(
              labelText: 'Name in Bengali (বাংলা)',
              helperText: 'Shown when the customer uses the app in Bengali',
              border: OutlineInputBorder(),
            ),
            validator: (v) => _checkBengali(v, required: _isNew),
          ),
        if (widget.kind != CatalogKind.group) ...[
          TextFormField(
            key: const Key('description_en'),
            controller: _description,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Description in English',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          if (widget.canTranslate)
            TextFormField(
              key: const Key('description_bn'),
              controller: _descriptionBn,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Description in Bengali (বাংলা)',
                helperText: 'Left empty, the English text is shown',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (v) => _checkBengali(v, required: false),
            ),
        ],
        if (_isService) ...[
          TextFormField(
            key: const Key('price'),
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9.]'))],
            decoration: const InputDecoration(labelText: 'Price (₹)', border: OutlineInputBorder()),
            validator: (v) => (double.tryParse((v ?? '').trim()) ?? 0) <= 0 ? 'Enter the price' : null,
          ),
          TextFormField(
            controller: _minutes,
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            decoration: const InputDecoration(labelText: 'Duration (minutes)', border: OutlineInputBorder()),
            validator: _whole(1, 10000),
          ),
          if (widget.canLimitWorkers) ...[
            TextFormField(
              controller: _quantity,
              keyboardType: TextInputType.number,
              inputFormatters: digits,
              decoration: const InputDecoration(
                labelText: 'Most per booking',
                helperText: 'Workers, cars, bikes, trees… 1 hides the choice in the app.',
                border: OutlineInputBorder(),
              ),
              validator: _whole(1, 10),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show as "Starting" price'),
              value: _isStarting,
              onChanged: (v) => setState(() => _isStarting = v),
            ),
          ],
        ],
        if (widget.kind != CatalogKind.group) _photo(),
      ],
    );
  }

  Widget _photo() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_imageUrl?.isNotEmpty ?? false)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              _imageUrl!,
              height: 120,
              width: 160,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const SizedBox(height: 120, width: 160, child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        ),
      OutlinedButton.icon(
        onPressed: _uploading ? null : _pickImage,
        icon: const Icon(Icons.photo_library_outlined, size: 18),
        label: Text(
          _uploading
              ? 'Uploading…'
              : (_imageUrl?.isNotEmpty ?? false)
              ? 'Change photo'
              : 'Choose photo',
        ),
      ),
      if (_uploadError != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_uploadError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
    ],
  );
}
