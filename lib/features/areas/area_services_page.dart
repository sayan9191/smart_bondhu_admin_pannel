import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/data/models/area_models.dart';
import 'package:smartbandhu_admin/widgets/maintenance_view.dart';

/// Turns single services on or off in one area.
class AreaServicesPage extends StatefulWidget {
  const AreaServicesPage({super.key, required this.api, required this.area});

  final AdminApi api;
  final ServiceArea area;

  @override
  State<AreaServicesPage> createState() => _AreaServicesPageState();
}

class _AreaServicesPageState extends State<AreaServicesPage> {
  List<AreaServiceRow>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await widget.api.getAreaServices(widget.area.id);
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = AppErrorMapper.message(e));
    }
  }

  Future<void> _set(List<String> ids, bool value) async {
    try {
      final rows = await widget.api.setAreaServices(widget.area.id, ids, value);
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppErrorMapper.message(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<AreaServiceRow>>{};
    for (final row in _rows ?? const <AreaServiceRow>[]) {
      groups.putIfAbsent(row.categoryName, () => []).add(row);
    }
    return Scaffold(
      appBar: AppBar(title: Text('Services in ${widget.area.name}')),
      body: _error != null
          ? MaintenanceView(message: _error, onRetry: _load)
          : _rows == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  children: [
                    for (final MapEntry(key: category, value: rows) in groups.entries)
                      ExpansionTile(
                        title: Text(category),
                        subtitle: Text('${rows.where((r) => r.isAvailable).length} of ${rows.length} on'),
                        trailing: Switch(
                          value: rows.any((r) => r.isAvailable),
                          onChanged: (v) => _set([for (final r in rows) r.serviceId], v),
                        ),
                        children: [
                          for (final r in rows)
                            SwitchListTile(
                              dense: true,
                              title: Text(r.serviceName),
                              subtitle: Text(
                                r.partnerCount == 0
                                    ? 'No partner here: customers cannot book'
                                    : '${r.partnerCount} partner(s)',
                              ),
                              value: r.isAvailable,
                              onChanged: (v) => _set([r.serviceId], v),
                            ),
                        ],
                      ),
                  ],
                ),
    );
  }
}
