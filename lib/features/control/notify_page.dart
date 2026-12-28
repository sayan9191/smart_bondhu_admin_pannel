import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';
import 'package:smartbandhu_admin/widgets/form_scaffold.dart';

/// Writes a notification for every customer, or for [customer] only.
class NotifyPage extends StatefulWidget {
  const NotifyPage({super.key, required this.api, required this.onSent, this.customer});

  final AdminApi api;
  final ValueChanged<BroadcastResult> onSent;
  final AdminUser? customer;

  @override
  State<NotifyPage> createState() => _NotifyPageState();
}

class _NotifyPageState extends State<NotifyPage> {
  static const _pages = {
    'home': 'Home page',
    'offers': 'Offers',
    'bookings': 'Their bookings',
    'category': 'A category',
    'service': 'A service',
  };

  final _title = TextEditingController();
  final _body = TextEditingController();
  String _opens = 'home';
  String? _target;
  bool? _pushReady;
  List<AdminCatalogCategory>? _catalog;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await widget.api.getAppSettings();
      if (mounted) setState(() => _pushReady = settings.pushReady);
      final catalog = await widget.api.getCatalog();
      if (mounted) setState(() => _catalog = catalog.where((c) => c.isActive).toList());
    } catch (_) {
      // Sending still works; only the lists stay empty.
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  String get _who => widget.customer == null ? 'all customers' : widget.customer!.fullName ?? 'this customer';

  Future<bool> _confirm() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Send to $_who?'),
        content: Text('${_title.text.trim()}\n\n${_body.text.trim()}\n\nA sent notification cannot be taken back.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Send')),
        ],
      ),
    );
    return sure ?? false;
  }

  Future<void> _send() async {
    final result = await widget.api.sendNotification(
      title: _title.text.trim(),
      body: _body.text.trim(),
      screen: _opens,
      category: _opens == 'category' ? _target : null,
      serviceId: _opens == 'service' ? _target : null,
      userId: widget.customer?.id,
    );
    widget.onSent(result);
  }

  Map<String, String> get _targets => {
        for (final category in _catalog ?? const <AdminCatalogCategory>[])
          if (_opens == 'category')
            category.slug: category.name
          else
            for (final group in category.subCategories)
              if (group.isActive)
                for (final service in group.services)
                  if (service.isActive) service.id: '${service.name} (${category.name})',
      };

  @override
  Widget build(BuildContext context) {
    final needsTarget = _opens == 'category' || _opens == 'service';
    String? required(String? value) => (value ?? '').trim().isEmpty ? 'Please fill this in' : null;
    return FormScaffold(
      title: 'Send notification',
      saveLabel: 'Send',
      busyLabel: 'Sending…',
      confirm: _confirm,
      onSave: _send,
      fields: [
        Text('To $_who', style: Theme.of(context).textTheme.titleMedium),
        if (_pushReady == false)
          const Text(
            'Phones are not connected yet: the server still needs the Firebase key. '
            'Until then customers see this only under the bell inside the app.',
            style: TextStyle(color: AppColors.error),
          ),
        TextFormField(
          controller: _title,
          maxLength: 60,
          validator: required,
          decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
        ),
        TextFormField(
          controller: _body,
          maxLength: 200,
          minLines: 2,
          maxLines: 4,
          validator: required,
          decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder()),
        ),
        DropdownButtonFormField<String>(
          initialValue: _opens,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Opens when tapped', border: OutlineInputBorder()),
          items: [
            for (final MapEntry(key: value, value: label) in _pages.entries)
              DropdownMenuItem(value: value, child: Text(label)),
          ],
          onChanged: (value) => setState(() {
            _opens = value ?? 'home';
            _target = null;
          }),
        ),
        if (needsTarget)
          DropdownButtonFormField<String>(
            key: ValueKey(_opens),
            initialValue: _target,
            isExpanded: true,
            validator: (value) => value == null ? 'Please choose one' : null,
            decoration: InputDecoration(
              labelText: _catalog == null ? 'Loading…' : _pages[_opens],
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final MapEntry(key: value, value: label) in _targets.entries)
                DropdownMenuItem(value: value, child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (value) => setState(() => _target = value),
          ),
      ],
    );
  }
}

/// Opens the form and says how many people got the notification.
Future<void> openNotifyPage(BuildContext context, AdminApi api, {AdminUser? customer}) async {
  BroadcastResult? sent;
  await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => NotifyPage(api: api, customer: customer, onSent: (r) => sent = r)),
  );
  final result = sent;
  if (result == null || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        'Sent to ${result.recipients} ${result.recipients == 1 ? 'customer' : 'customers'}, '
        '${result.delivered} ${result.delivered == 1 ? 'phone' : 'phones'}',
      ),
    ),
  );
}
