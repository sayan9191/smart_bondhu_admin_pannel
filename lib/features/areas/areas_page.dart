import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/core/utils/formatters.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';
import 'package:smartbandhu_admin/data/models/area_models.dart';
import 'package:smartbandhu_admin/features/areas/area_services_page.dart';
import 'package:smartbandhu_admin/features/areas/partner_form_page.dart';
import 'package:smartbandhu_admin/widgets/maintenance_view.dart';

/// Where booking is open, who works there and who is waiting for us.
class AreasPage extends StatefulWidget {
  const AreasPage({super.key, required this.api});

  final AdminApi api;

  @override
  State<AreasPage> createState() => _AreasPageState();
}

class _AreasPageState extends State<AreasPage> {
  List<ServiceArea> _areas = [];
  List<ServicePartner> _partners = [];
  List<WaitlistEntry> _waitlist = [];
  List<AdminCatalogCategory> _catalog = [];
  bool _loading = true;
  String? _error;
  bool _missingOnServer = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final (areas, partners, waitlist, catalog) = await (
        widget.api.getAreas(),
        widget.api.getPartners(),
        widget.api.getWaitlist(),
        widget.api.getCatalog(),
      ).wait;
      if (!mounted) return;
      setState(() {
        _areas = areas;
        _partners = partners;
        _waitlist = waitlist;
        _catalog = catalog;
        _loading = false;
        _error = null;
        _missingOnServer = false;
      });
    } catch (e) {
      if (!mounted) return;
      final cause = e is ParallelWaitError ? _firstError(e) : e;
      setState(() {
        _missingOnServer = cause is DioException && cause.response?.statusCode == 404;
        _error = AppErrorMapper.message(cause);
        _loading = false;
      });
    }
  }

  Object _firstError(ParallelWaitError error) {
    final (a, b, c, d) = error.errors as (AsyncError?, AsyncError?, AsyncError?, AsyncError?);
    return (a ?? b ?? c ?? d)?.error ?? error;
  }

  void _toast(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs a change, reloads, and shows the server's reason if it fails.
  Future<bool> _run(Future<void> Function() change) async {
    try {
      await change();
      await _load();
      return true;
    } catch (e) {
      _toast(AppErrorMapper.message(e));
      return false;
    }
  }

  Future<void> _editArea([ServiceArea? area]) async {
    final name = TextEditingController(text: area?.name);
    final city = TextEditingController(text: area?.city ?? 'Kolkata');
    final district = TextEditingController(text: area?.district ?? 'Kolkata');
    final state = TextEditingController(text: area?.state ?? 'West Bengal');
    final pins = TextEditingController(text: area?.pincodes.map((p) => p.pincode).join(', '));

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(area == null ? 'Add area' : 'Edit area'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Area name')),
              TextField(controller: city, decoration: const InputDecoration(labelText: 'City')),
              TextField(controller: district, decoration: const InputDecoration(labelText: 'District')),
              TextField(controller: state, decoration: const InputDecoration(labelText: 'State')),
              TextField(
                controller: pins,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'PIN codes',
                  helperText: 'Separate with commas, e.g. 700091, 700064',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (save != true) return;
    await _run(
      () => widget.api.saveArea({
        'name': name.text.trim(),
        'city': city.text.trim(),
        'district': district.text.trim(),
        'state': state.text.trim(),
        'pincodes': pins.text.split(RegExp(r'[,\n;]+')).map((p) => p.trim()).where((p) => p.isNotEmpty).toList(),
      }, id: area?.id),
    );
  }

  Future<void> _deleteArea(ServiceArea area) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${area.name}?'),
        content: const Text(
          'Its PIN codes, service switches and partner links are removed. '
          'To stop booking for a while, switch the area off instead.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) await _run(() => widget.api.deleteArea(area.id));
  }

  Future<void> _notify(ServiceArea area) async {
    await _run(() async {
      final (notified, call) = await widget.api.notifyWaitlist(area.id);
      _toast(
        'Notified $notified customer(s) in the app.'
        '${call > 0 ? ' $call website sign-up(s) need a phone call.' : ''}',
      );
    });
  }

  Future<void> _openPartner([ServicePartner? partner]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PartnerFormPage(api: widget.api, areas: _areas, catalog: _catalog, partner: partner),
      ),
    );
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    if (_error != null) {
      return MaintenanceView(
        title: _missingOnServer ? 'Areas are not switched on yet' : null,
        message: _missingOnServer
            ? 'The live server needs a database update before areas and partners can be used. '
                'Until then, customers can book from every PIN code.'
            : _error,
        onRetry: () {
          setState(() => _loading = true);
          _load();
        },
      );
    }
    final waiting = _waitlist.where((w) => !w.notified).length;
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          TabBar(
            tabs: [
              const Tab(text: 'Areas'),
              const Tab(text: 'Partners'),
              Tab(text: waiting > 0 ? 'Waiting ($waiting)' : 'Waiting'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _tab(
                  addLabel: 'Add area',
                  onAdd: _editArea,
                  empty: 'No areas yet. Add one with its PIN codes.',
                  children: [for (final a in _areas) _areaCard(a)],
                ),
                _tab(
                  addLabel: 'Add partner',
                  onAdd: _openPartner,
                  empty: 'No partners yet. Customers can only book where a partner is available.',
                  children: [for (final p in _partners) _partnerCard(p)],
                ),
                _tab(
                  empty: 'Nobody is waiting yet.',
                  children: [for (final w in _waitlist) _waitlistCard(w)],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab({
    String? addLabel,
    VoidCallback? onAdd,
    required String empty,
    required List<Widget> children,
  }) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (addLabel != null)
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add, size: 18),
                label: Text(addLabel),
              ),
            ),
          const SizedBox(height: 8),
          if (children.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(empty)),
          ...children,
        ],
      ),
    );
  }

  Widget _areaCard(ServiceArea area) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(area.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${area.city}, ${area.state}\n'
                '${area.isActive ? 'Booking open' : 'Booking closed'} · ${area.partnerCount} partner(s)',
              ),
              value: area.isActive,
              onChanged: (v) => _run(() => widget.api.saveArea({'is_active': v}, id: area.id)),
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final p in area.pincodes)
                  FilterChip(
                    label: Text(p.pincode),
                    selected: p.isActive,
                    onSelected: (v) => _run(() => widget.api.setPincodeActive(area.id, p.pincode, v)),
                  ),
              ],
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => AreaServicesPage(api: widget.api, area: area)),
                  ),
                  child: const Text('Services'),
                ),
                TextButton(onPressed: () => _editArea(area), child: const Text('Edit')),
                TextButton(
                  onPressed: () => _deleteArea(area),
                  child: const Text('Delete', style: TextStyle(color: AppColors.error)),
                ),
                if (area.isActive && area.waitingCount > 0)
                  TextButton.icon(
                    onPressed: () => _notify(area),
                    icon: const Icon(Icons.campaign_outlined, size: 18),
                    label: Text('Notify ${area.waitingCount} waiting'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _partnerCard(ServicePartner partner) {
    final names = [for (final a in _areas) if (partner.areaIds.contains(a.id)) a.name];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => _openPartner(partner),
        title: Text(partner.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          '${partner.phone ?? ''}\n'
          '${partner.serviceIds.length} service(s) · ${names.isEmpty ? 'No area' : names.join(', ')}'
          '${partner.status == 'verified' ? '' : ' · ${formatStatus(partner.status)}'}',
        ),
        trailing: Switch(
          value: partner.isAvailable,
          onChanged: (v) => _run(() => widget.api.savePartner({'is_available': v}, id: partner.id)),
        ),
      ),
    );
  }

  Widget _waitlistCard(WaitlistEntry entry) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          entry.notified ? Icons.check_circle_outline : Icons.hourglass_empty,
          color: entry.notified ? AppColors.success : AppColors.warning,
        ),
        title: Text('PIN ${entry.pincode}${entry.city == null ? '' : ' · ${entry.city}'}'),
        subtitle: Text(
          [
            entry.name ?? 'Customer',
            if (entry.phone != null) entry.phone!,
            if (entry.serviceName != null) entry.serviceName!,
            if (!entry.hasAppAccount) 'website, call to tell them',
            dateTimeFormat.format(entry.createdAt),
          ].join(' · '),
        ),
      ),
    );
  }
}
