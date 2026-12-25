import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';
import 'package:smartbandhu_admin/features/coupons/offer_form_page.dart';
import 'package:smartbandhu_admin/widgets/maintenance_view.dart';

/// Offers (discount codes) and rewards, as customers see them in the app's
/// Offers tab. Changes show there without a new app build.
class CouponsPage extends StatefulWidget {
  const CouponsPage({super.key, required this.api});

  final AdminApi api;

  @override
  State<CouponsPage> createState() => _CouponsPageState();
}

class _CouponsPageState extends State<CouponsPage> {
  List<Offer> _offers = [];

  /// Null when the server cannot store rewards yet.
  List<Reward>? _rewards;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final (offers, settings) = await (widget.api.getOffers(), widget.api.getAppSettings()).wait;
      if (!mounted) return;
      setState(() {
        _offers = offers;
        _rewards = settings.rewards;
        _error = null;
        _loading = false;
      });
    } on ParallelWaitError catch (e) {
      final errors = e.errors as (AsyncError?, AsyncError?);
      _failed((errors.$1 ?? errors.$2)!.error);
    } catch (e) {
      _failed(e);
    }
  }

  void _failed(Object error) {
    if (!mounted) return;
    final message = AppErrorMapper.message(error);
    if (_offers.isNotEmpty) _toast(message);
    setState(() {
      _error = _offers.isEmpty ? message : null;
      _loading = false;
    });
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs one change, then shows the server's current list.
  Future<void> _change(Future<void> Function() action, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      _toast(done);
      await _load();
    } catch (e) {
      _toast(AppErrorMapper.message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openOffer([Offer? offer]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => OfferFormPage(api: widget.api, offer: offer)),
    );
    if (saved != true) return;
    _toast('Offer saved');
    await _load();
  }

  Future<void> _openReward([int? index]) async {
    final rewards = [..._rewards!];
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RewardFormPage(
          reward: index == null ? null : rewards[index],
          onSave: (reward) {
            index == null ? rewards.add(reward) : rewards[index] = reward;
            return widget.api.saveRewards(rewards);
          },
        ),
      ),
    );
    if (saved != true) return;
    _toast('Reward saved');
    await _load();
  }

  Future<bool> _confirmDelete(String name) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Delete $name?'),
          content: const Text('Customers will no longer see it. This cannot be undone.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    if (_error != null) return MaintenanceView(message: _error, onRetry: _load);

    final text = Theme.of(context).textTheme;
    final rewards = _rewards;
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text('Offers & rewards', style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'Shown on the home screen and in the Offers tab of the customer app.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          _Heading(title: 'Offers', button: 'Add offer', onAdd: _busy ? null : _openOffer),
          if (_offers.isEmpty) const _Empty('No offers yet. Tap "Add offer" to create one.'),
          for (final offer in _offers) _offerCard(offer),
          const SizedBox(height: 20),
          _Heading(title: 'Rewards', button: 'Add reward', onAdd: _busy || rewards == null ? null : _openReward),
          if (rewards == null)
            const _Empty('Rewards can be added after the new server is live.')
          else if (rewards.isEmpty)
            const _Empty('No rewards yet. Customers do not see a Rewards section until you add one.'),
          for (final (i, reward) in (rewards ?? const <Reward>[]).indexed) _rewardCard(i, reward),
        ],
      ),
    );
  }

  Widget _offerCard(Offer offer) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            onTap: _busy ? null : () => _openOffer(offer),
            leading: Icon(Icons.local_offer, color: offer.isActive ? AppColors.primary : AppColors.textSecondary),
            title: Text(offer.code, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text([offer.discountText, offer.minimumText, if (offer.description != null) offer.description!].join('\n')),
            trailing: Switch(
              value: offer.isActive,
              onChanged: _busy
                  ? null
                  : (on) => _change(
                        () => widget.api.setOfferActive(offer.id, on),
                        on ? '${offer.code} is now shown to customers' : '${offer.code} is now hidden',
                      ),
            ),
          ),
          const Divider(height: 1),
          Row(
            children: [
              _CardButton(icon: Icons.edit_outlined, label: 'Edit', onTap: _busy ? null : () => _openOffer(offer)),
              _CardButton(
                icon: Icons.copy_outlined,
                label: 'Copy code',
                onTap: () {
                  Clipboard.setData(ClipboardData(text: offer.code));
                  _toast('${offer.code} copied');
                },
              ),
              _CardButton(
                icon: Icons.delete_outline,
                label: 'Delete',
                color: Colors.red,
                onTap: _busy
                    ? null
                    : () async {
                        if (await _confirmDelete(offer.code)) {
                          await _change(() => widget.api.deleteOffer(offer.id), '${offer.code} deleted');
                        }
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rewardCard(int index, Reward reward) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            onTap: _busy ? null : () => _openReward(index),
            leading: const Icon(Icons.card_giftcard, color: AppColors.primary),
            title: Text(reward.title, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: reward.detail.isEmpty ? null : Text(reward.detail),
          ),
          const Divider(height: 1),
          Row(
            children: [
              _CardButton(icon: Icons.edit_outlined, label: 'Edit', onTap: _busy ? null : () => _openReward(index)),
              _CardButton(
                icon: Icons.delete_outline,
                label: 'Delete',
                color: Colors.red,
                onTap: _busy
                    ? null
                    : () async {
                        if (await _confirmDelete(reward.title)) {
                          final left = [..._rewards!]..removeAt(index);
                          await _change(() => widget.api.saveRewards(left), 'Reward deleted');
                        }
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title, required this.button, required this.onAdd});

  final String title;
  final String button;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          ),
          FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add, size: 18), label: Text(button)),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) =>
      Card(child: Padding(padding: const EdgeInsets.all(20), child: Text(message)));
}

class _CardButton extends StatelessWidget {
  const _CardButton({required this.icon, required this.label, required this.onTap, this.color});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: TextButton.icon(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: color ?? AppColors.primary,
            shape: const RoundedRectangleBorder(),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
          icon: Icon(icon, size: 18),
          label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
}
