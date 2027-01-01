import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/core/utils/formatters.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';
import 'package:smartbandhu_admin/widgets/call_button.dart';
import 'package:smartbandhu_admin/widgets/maintenance_view.dart';
import 'package:smartbandhu_admin/widgets/status_badge.dart';

const _statuses = [
  'pending',
  'confirmed',
  'assigned',
  'in_progress',
  'completed',
  'cancelled',
  'refunded',
];

class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key, required this.api});

  final AdminApi api;

  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> {
  Paginated<AdminBooking>? _data;
  int _page = 1;
  String _statusFilter = '';
  String _search = '';
  bool _loading = true;
  String? _error;
  String? _updatingId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.getBookings(
        page: _page,
        status: _statusFilter.isEmpty ? null : _statusFilter,
        search: _search,
      );
      if (!mounted) return;
      setState(() {
        _data = data;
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

  Future<void> _updateStatus(AdminBooking booking, String status) async {
    setState(() => _updatingId = booking.id);
    try {
      await widget.api.updateBookingStatus(booking.id, status);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppErrorMapper.message(e))),
      );
    } finally {
      if (mounted) setState(() => _updatingId = null);
    }
  }

  Future<void> _assignPartner(AdminBooking booking) async {
    setState(() => _updatingId = booking.id);
    try {
      final partners = await widget.api.getPartnersForBooking(booking.id);
      if (!mounted) return;
      final partnerId = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Assign partner'),
          children: [
            if (partners.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Text(
                  'No partner is free for this service, PIN code and time. '
                  'Add or switch on a partner in Areas & partners.',
                ),
              ),
            for (final p in partners)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, p.id),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.engineering_outlined),
                  title: Text(p.name),
                  subtitle: p.phone == null ? null : Text(p.phone!),
                ),
              ),
          ],
        ),
      );
      if (partnerId == null) return;
      await widget.api.assignPartner(booking.id, partnerId);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppErrorMapper.message(e))),
      );
    } finally {
      if (mounted) setState(() => _updatingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bookings',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Search booking #, name…',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (value) {
                  _page = 1;
                  _search = value.trim();
                  _load();
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _statusFilter.isEmpty ? '' : _statusFilter,
                decoration: const InputDecoration(
                  labelText: 'Status filter',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(value: '', child: Text('All statuses')),
                  ..._statuses.map(
                    (s) => DropdownMenuItem(value: s, child: Text(formatStatus(s))),
                  ),
                ],
                onChanged: (value) {
                  _page = 1;
                  _statusFilter = value ?? '';
                  _load();
                },
              ),
            ],
          ),
        ),
        if (_error != null)
          Expanded(child: MaintenanceView(message: _error, onRetry: _load))
        else
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _data == null || _data!.items.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 120),
                            Center(child: Text('No bookings found')),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _data!.items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final booking = _data!.items[index];
                            return _BookingTile(
                              booking: booking,
                              updating: _updatingId == booking.id,
                              onStatusChanged: (status) => _updateStatus(booking, status),
                              onAssign: () => _assignPartner(booking),
                            );
                          },
                        ),
                ),
        ),
        if (_data != null && _data!.totalPages > 1)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _page > 1
                      ? () {
                          _page--;
                          _load();
                        }
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('Page $_page of ${_data!.totalPages}'),
                IconButton(
                  onPressed: _page < _data!.totalPages
                      ? () {
                          _page++;
                          _load();
                        }
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BookingTile extends StatelessWidget {
  const _BookingTile({
    required this.booking,
    required this.updating,
    required this.onStatusChanged,
    required this.onAssign,
  });

  final AdminBooking booking;
  final bool updating;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.bookingNumber,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
                StatusBadge(status: booking.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              booking.quantity > 1 ? '${booking.serviceName} · ${booking.quantityText}' : booking.serviceName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              booking.customerName ?? booking.customerEmail ?? 'Customer',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (booking.customerPhone?.trim().isNotEmpty ?? false) CallButton(phone: booking.customerPhone!),
            const SizedBox(height: 4),
            Text(
              '${dateTimeFormat.format(booking.scheduledAt)} · ${currencyFormat.format(booking.totalAmount)}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            if (booking.addressSummary != null) ...[
              const SizedBox(height: 4),
              Text(
                [booking.addressSummary!, if (booking.postalCode != null) 'PIN ${booking.postalCode}'].join(' · '),
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
            if (booking.cancelReason != null) ...[
              const SizedBox(height: 6),
              Text(
                'Cancelled by customer: ${booking.cancelReason}',
                style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.engineering_outlined, size: 18, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Expanded(child: Text(booking.vendorName ?? 'No partner assigned')),
                if (booking.canAssignPartner)
                  TextButton(
                    onPressed: updating ? null : onAssign,
                    child: Text(booking.vendorName == null ? 'Assign partner' : 'Change'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              key: ValueKey('${booking.id}-${booking.status}'),
              initialValue: booking.status,
              decoration: const InputDecoration(
                labelText: 'Update status',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: _statuses
                  .map((s) => DropdownMenuItem(value: s, child: Text(formatStatus(s))))
                  .toList(),
              onChanged: updating ? null : (value) {
                if (value != null && value != booking.status) {
                  onStatusChanged(value);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
