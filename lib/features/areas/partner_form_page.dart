import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';
import 'package:smartbandhu_admin/core/utils/formatters.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';
import 'package:smartbandhu_admin/data/models/area_models.dart';

/// Add or edit a service partner: who they are, where they work, what they do.
class PartnerFormPage extends StatefulWidget {
  const PartnerFormPage({
    super.key,
    required this.api,
    required this.areas,
    required this.catalog,
    this.partner,
  });

  final AdminApi api;
  final List<ServiceArea> areas;
  final List<AdminCatalogCategory> catalog;
  final ServicePartner? partner;

  @override
  State<PartnerFormPage> createState() => _PartnerFormPageState();
}

class _PartnerFormPageState extends State<PartnerFormPage> {
  late final _name = TextEditingController(text: widget.partner?.name);
  late final _phone = TextEditingController(text: widget.partner?.phone);
  late final _areaIds = {...?widget.partner?.areaIds};
  late final _serviceIds = {...?widget.partner?.serviceIds};
  late String _status = widget.partner?.status ?? 'verified';
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final editing = widget.partner != null;
    try {
      await widget.api.savePartner({
        'name': _name.text.trim(),
        if (!editing) 'phone': _phone.text.trim(),
        if (editing) 'status': _status,
        'area_ids': _areaIds.toList(),
        'service_ids': _serviceIds.toList(),
      }, id: widget.partner?.id);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppErrorMapper.message(e))));
    }
  }

  void _toggle(Set<String> selected, Iterable<String> ids, bool on) =>
      setState(() => on ? selected.addAll(ids) : selected.removeAll(ids.toSet()));

  @override
  Widget build(BuildContext context) {
    final heading = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: Text(widget.partner == null ? 'Add partner' : 'Edit partner')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
          TextField(
            controller: _phone,
            enabled: widget.partner == null,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Mobile number (10 digits)'),
          ),
          if (widget.partner != null) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status (only Verified can get bookings)'),
              items: [
                for (final s in const ['pending', 'verified', 'rejected', 'suspended'])
                  DropdownMenuItem(value: s, child: Text(formatStatus(s))),
              ],
              onChanged: (v) => setState(() => _status = v ?? _status),
            ),
          ],
          const SizedBox(height: 20),
          Text('Works in these areas', style: heading),
          for (final a in widget.areas)
            CheckboxListTile(
              dense: true,
              title: Text(a.name),
              subtitle: Text('${a.city}, ${a.state}${a.isActive ? '' : ' · booking closed'}'),
              value: _areaIds.contains(a.id),
              onChanged: (v) => _toggle(_areaIds, [a.id], v ?? false),
            ),
          const SizedBox(height: 12),
          Text('Does these services', style: heading),
          for (final c in widget.catalog) _categoryTile(c),
          const SizedBox(height: 20),
          FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Save partner')),
        ],
      ),
    );
  }

  Widget _categoryTile(AdminCatalogCategory category) {
    final services = [for (final s in category.subCategories) ...s.services];
    if (services.isEmpty) return const SizedBox.shrink();
    final ids = [for (final s in services) s.id];
    final count = ids.where(_serviceIds.contains).length;
    return ExpansionTile(
      title: Text(category.name),
      subtitle: Text('$count of ${ids.length} chosen'),
      leading: Checkbox(
        tristate: true,
        value: count == 0 ? false : (count == ids.length ? true : null),
        onChanged: (_) => _toggle(_serviceIds, ids, count != ids.length),
      ),
      children: [
        for (final s in services)
          CheckboxListTile(
            dense: true,
            title: Text(s.name),
            value: _serviceIds.contains(s.id),
            onChanged: (v) => _toggle(_serviceIds, [s.id], v ?? false),
          ),
      ],
    );
  }
}
