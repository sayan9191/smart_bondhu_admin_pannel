import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';
import 'package:smartbandhu_admin/features/control/notify_page.dart';
import 'package:smartbandhu_admin/widgets/maintenance_view.dart';

class ControlPage extends StatefulWidget {
  const ControlPage({super.key, required this.api});

  final AdminApi api;

  @override
  State<ControlPage> createState() => _ControlPageState();
}

class _ControlPageState extends State<ControlPage> {
  AppSettings? _settings;
  bool _loading = true;
  bool _saving = false;
  bool _mustUpdate = false;
  String? _error;

  final _maintenanceMessageController = TextEditingController();
  final _pausedMessageController = TextEditingController();
  final _latestVersionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _maintenanceMessageController.dispose();
    _pausedMessageController.dispose();
    _latestVersionController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await widget.api.getAppSettings();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _maintenanceMessageController.text = settings.maintenanceMessage;
        _pausedMessageController.text = settings.bookingPausedMessage;
        _showUpdate(settings);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppErrorMapper.message(e);
        _loading = false;
      });
    }
  }

  void _showUpdate(AppSettings settings) {
    _latestVersionController.text = settings.latestAndroidVersion;
    _mustUpdate = settings.mustUpdate;
  }

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<bool> _confirmLock(String version) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Is $version in the Play Store?'),
          content: Text(
            'Customers with an older app cannot use it until they update to $version. '
            'If that version is not in the Play Store yet, they are locked out.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes, it is there')),
          ],
        ),
      ) ??
      false;

  Future<void> _saveSettings() async {
    final current = _settings;
    if (current == null) return;
    final latest = _latestVersionController.text.trim();
    if (!RegExp(r'^\d+(\.\d+){1,3}$').hasMatch(latest)) return _say('Write the version like 1.3.0');
    final min = current.minVersionFor(latest, must: _mustUpdate);
    if (_mustUpdate && min != current.minAndroidVersion && !await _confirmLock(latest)) return;
    if (!mounted) return;
    setState(() => _saving = true);
    try {
      final updated = await widget.api.updateAppSettings(
        current.copyWith(
          maintenanceMessage: _maintenanceMessageController.text.trim(),
          bookingPausedMessage: _pausedMessageController.text.trim(),
          latestAndroidVersion: latest,
          minAndroidVersion: min,
        ),
      );
      if (!mounted) return;
      setState(() {
        _settings = updated;
        _showUpdate(updated);
      });
      _say('App settings saved');
    } catch (e) {
      if (mounted) _say(AppErrorMapper.message(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null || _settings == null) {
      return MaintenanceView(message: _error, onRetry: _load);
    }

    final settings = _settings!;

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'App control',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Notifications, updates, reminders and maintenance',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.notifications_active_outlined, color: AppColors.primary),
              title: const Text('Send notification', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                settings.pushReady
                    ? 'To all customers. For one customer, open Users.'
                    : 'Phones are not connected yet: the server needs the Firebase key.',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => openNotifyPage(context, widget.api),
            ),
          ),
          const SizedBox(height: 12),
          if (settings.canPauseBooking) ...[
            _SectionCard(
              title: 'Stop all booking',
              icon: Icons.pause_circle_outline,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Booking closed everywhere'),
                  subtitle: const Text(
                    'Customers can still open the app but cannot book. '
                    'To stop one service only, open the menu beside it in Catalog.',
                  ),
                  value: settings.bookingPaused,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _settings = settings.copyWith(bookingPaused: value)),
                ),
                TextField(
                  controller: _pausedMessageController,
                  maxLines: 2,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    labelText: 'Message customers see',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          _SectionCard(
            title: 'Maintenance mode',
            icon: Icons.home_repair_service_outlined,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Under maintenance'),
                subtitle: const Text('Closes the customer app and shows your message until you switch this off'),
                value: settings.maintenanceMode,
                onChanged: _saving
                    ? null
                    : (value) => setState(
                          () => _settings = settings.copyWith(maintenanceMode: value),
                        ),
              ),
              TextField(
                controller: _maintenanceMessageController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Maintenance message',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'App update',
            icon: Icons.system_update_alt_outlined,
            children: [
              const Text(
                'After a new version is live in the Play Store, write its number here. '
                'Customers with an older app then see an update message.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _latestVersionController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Newest version in the Play Store',
                  hintText: '1.3.0',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Customers must update'),
                subtitle: Text(
                  _mustUpdate
                      ? 'Older apps stay closed until they update'
                      : 'They can tap Later and go on using the app',
                ),
                value: _mustUpdate,
                onChanged: _saving ? null : (value) => setState(() => _mustUpdate = value),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Automatic reminder',
            icon: Icons.alarm_outlined,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Remind customers who did not book'),
                subtitle: const Text(
                  'One reminder for the service they looked at most. At most once a day, never at night.',
                ),
                value: settings.reminderEnabled,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _settings = settings.copyWith(reminderEnabled: value)),
              ),
              DropdownButtonFormField<int>(
                key: ValueKey(settings.reminderAfterHours),
                initialValue: settings.reminderAfterHours,
                decoration: const InputDecoration(
                  labelText: 'Send it after',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  for (final hours in {1, 3, 6, 12, 24, settings.reminderAfterHours}.toList()..sort())
                    DropdownMenuItem(value: hours, child: Text(hours == 1 ? '1 hour' : '$hours hours')),
                ],
                onChanged: _saving || !settings.reminderEnabled
                    ? null
                    : (value) => setState(() => _settings = settings.copyWith(reminderAfterHours: value)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _saveSettings,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving…' : 'Save app settings'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
