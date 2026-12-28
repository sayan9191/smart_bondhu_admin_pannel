import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/core/utils/formatters.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';
import 'package:smartbandhu_admin/features/catalog/catalog_form_page.dart';
import 'package:smartbandhu_admin/widgets/maintenance_view.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, required this.api});

  final AdminApi api;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  List<AdminCatalogCategory> _categories = [];
  bool _loading = true;
  String? _error;

  // Ids of categories the user has expanded. Collapsed categories render only
  // their header row (no hidden sub-tree), which keeps layout simple and safe.
  final Set<String> _expanded = <String>{};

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
      final categories = await widget.api.getCatalog();
      if (!mounted) return;
      setState(() {
        _categories = categories;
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

  // Refresh the data WITHOUT blanking the screen to a spinner (used after
  // add / edit / delete and on pull-to-refresh).
  Future<void> _refresh() async {
    try {
      final categories = await widget.api.getCatalog();
      if (!mounted) return;
      setState(() => _categories = categories);
    } catch (_) {
      // Ignore a transient refresh failure (e.g. a serverless cold start):
      // the data already on screen stays and the next action refreshes it.
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<bool> _confirmDelete(String what, {String? extra}) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Delete $what?'),
            content: Text(extra ?? 'This cannot be undone.'),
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
  }

  // ---------------- Pause / hide ----------------
  Future<void> _setState(String kind, String id, {bool? isActive, bool? isPaused, String? pauseMessage}) async {
    try {
      await widget.api.setCatalogState(
        kind,
        id,
        isActive: isActive,
        isPaused: isPaused,
        pauseMessage: pauseMessage,
      );
      await _refresh();
    } catch (e) {
      _toast(AppErrorMapper.message(e));
    }
  }

  /// Customers only see a service when its group and category are shown too,
  /// so showing one also shows what is above it.
  Future<void> _show(
    AdminCatalogCategory category, {
    AdminCatalogSubCategory? sub,
    AdminCatalogService? service,
  }) async {
    final parents = <String>[];
    try {
      if (service != null) await widget.api.setCatalogState('services', service.id, isActive: true);
      if (sub != null && !sub.isActive) {
        await widget.api.setCatalogState('sub-categories', sub.id, isActive: true);
        if (service != null) parents.add(sub.name);
      }
      if (!category.isActive) {
        await widget.api.setCatalogState('categories', category.id, isActive: true);
        if (sub != null) parents.add(category.name);
      }
      if (parents.isNotEmpty) _toast('Also shown in the app: ${parents.join(' and ')}');
    } catch (e) {
      _toast(AppErrorMapper.message(e));
    }
    await _refresh();
  }

  Future<void> _pause(String kind, String id, String name, String? lastMessage) async {
    final controller = TextEditingController(text: lastMessage ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Pause booking for "$name"?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('It stays visible in the app, but nobody can book it until you resume. '
                'Existing bookings are not changed.'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Message for customers (optional)',
                hintText: 'e.g. Back on Monday',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Pause')),
        ],
      ),
    );
    if (ok != true) return;
    await _setState(kind, id, isPaused: true, pauseMessage: controller.text.trim());
  }

  String _stateLabel({required bool isActive, bool isPaused = false}) => [
        if (isPaused) 'PAUSED',
        if (!isActive) 'HIDDEN',
      ].map((s) => ' · $s').join();

  // ---------------- Category ----------------
  bool get _canTranslate => _categories.isEmpty || _categories.first.canTranslate;

  Future<void> _openForm(CatalogFormPage page) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => page));
    if (saved != true || !mounted) return;
    _toast('Saved. Customers see it within a minute.');
    await _refresh();
  }

  Future<void> _addCategory() =>
      _openForm(CatalogFormPage(api: widget.api, kind: CatalogKind.category, canTranslate: _canTranslate));

  Future<void> _editCategory(AdminCatalogCategory category) => _openForm(CatalogFormPage(
        api: widget.api,
        kind: CatalogKind.category,
        id: category.id,
        name: category.name,
        nameBn: category.nameBn,
        description: category.description,
        descriptionBn: category.descriptionBn,
        imageUrl: category.imageUrl,
        canTranslate: _canTranslate,
      ));

  Future<void> _deleteCategory(AdminCatalogCategory category) async {
    final ok = await _confirmDelete('category "${category.name}"',
        extra: 'This also deletes its sub-categories and services. This cannot be undone.');
    if (!ok || !mounted) return;
    try {
      await widget.api.deleteCategory(category.id);
      await _refresh();
    } catch (e) {
      _toast(AppErrorMapper.message(e));
    }
  }

  // ---------------- Sub-category ----------------
  Future<void> _addSubCategory(AdminCatalogCategory category) => _openForm(CatalogFormPage(
        api: widget.api,
        kind: CatalogKind.group,
        parentId: category.id,
        parentName: category.name,
        canTranslate: _canTranslate,
      ));

  Future<void> _editSubCategory(AdminCatalogSubCategory sub) => _openForm(CatalogFormPage(
        api: widget.api,
        kind: CatalogKind.group,
        id: sub.id,
        name: sub.name,
        nameBn: sub.nameBn,
        canTranslate: _canTranslate,
      ));

  Future<void> _deleteSubCategory(AdminCatalogSubCategory sub) async {
    final ok = await _confirmDelete('sub-category "${sub.name}"',
        extra: 'This also deletes its services. This cannot be undone.');
    if (!ok || !mounted) return;
    try {
      await widget.api.deleteSubCategory(sub.id);
      await _refresh();
    } catch (e) {
      _toast(AppErrorMapper.message(e));
    }
  }

  // ---------------- Service ----------------
  Future<void> _addService(AdminCatalogCategory category, AdminCatalogSubCategory sub) => _openForm(CatalogFormPage(
        api: widget.api,
        kind: CatalogKind.service,
        parentId: sub.id,
        parentName: sub.name,
        canLimitWorkers: category.canPause,
        canTranslate: _canTranslate,
      ));

  Future<void> _editService(AdminCatalogService service) => _openForm(CatalogFormPage(
        api: widget.api,
        kind: CatalogKind.service,
        id: service.id,
        name: service.name,
        nameBn: service.nameBn,
        description: service.description,
        descriptionBn: service.descriptionBn,
        imageUrl: service.imageUrl,
        price: service.basePrice,
        minutes: service.durationMinutes,
        maxQuantity: service.maxQuantity,
        priceIsStarting: service.priceIsStarting,
        canLimitWorkers: service.canPause,
        canTranslate: _canTranslate,
      ));

  /// The link for an advertisement: it opens the app, or Play Store without the app.
  Future<void> _copyLink(String target) async {
    await Clipboard.setData(ClipboardData(
      text: 'https://smartbondhu.in/app/?$target&utm_source=meta&utm_medium=paid&utm_campaign=app',
    ));
    _toast('Ad link copied. Paste it as the website link of your ad.');
  }

  Future<void> _deleteService(AdminCatalogService service) async {
    final ok = await _confirmDelete('service "${service.name}"');
    if (!ok || !mounted) return;
    try {
      await widget.api.deleteService(service.id);
      await _refresh();
    } catch (e) {
      _toast(AppErrorMapper.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null) {
      return MaintenanceView(message: _error, onRetry: _load);
    }

    final itemCount = _categories.isEmpty ? 2 : _categories.length + 1;

    return RefreshIndicator(
      onRefresh: _refresh,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index == 0) return _header(context);
          if (_categories.isEmpty) {
            return const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No categories yet. Tap "Add category" to create one.'),
              ),
            );
          }
          return _categoryCard(_categories[index - 1]);
        },
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Catalog', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text('${_categories.length} categories',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          FilledButton.icon(onPressed: _addCategory, icon: const Icon(Icons.add, size: 18), label: const Text('Add category')),
        ],
      ),
    );
  }

  Widget _categoryCard(AdminCatalogCategory category) {
    final serviceCount = category.subCategories.fold<int>(0, (sum, sub) => sum + sub.services.length);
    final isOpen = _expanded.contains(category.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            onTap: () => setState(() {
              if (isOpen) {
                _expanded.remove(category.id);
              } else {
                _expanded.add(category.id);
              }
            }),
            title: Text(category.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              '${category.subCategories.length} sub-categories · $serviceCount services'
              '${_stateLabel(isActive: category.isActive, isPaused: category.isPaused)}'
              '${category.isActive && !category.hasVisibleServices ? ' · EMPTY: show or add a service' : ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(isOpen ? Icons.expand_less : Icons.expand_more, color: AppColors.textSecondary),
                PopupMenuButton<String>(
                  tooltip: 'Category options',
                  onSelected: (v) {
                    if (v == 'link') {
                      _copyLink('category=${category.slug}');
                    } else if (v == 'edit') {
                      _editCategory(category);
                    } else if (v == 'delete') {
                      _deleteCategory(category);
                    } else if (v == 'pause') {
                      _pause('categories', category.id, category.name, category.pauseMessage);
                    } else if (v == 'resume') {
                      _setState('categories', category.id, isPaused: false);
                    } else if (v == 'visibility') {
                      category.isActive ? _setState('categories', category.id, isActive: false) : _show(category);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit category')),
                    if (!category.canPause)
                      ...const <PopupMenuItem<String>>[]
                    else if (category.isPaused)
                      const PopupMenuItem(value: 'resume', child: Text('Resume booking'))
                    else
                      const PopupMenuItem(value: 'pause', child: Text('Pause booking')),
                    PopupMenuItem(value: 'visibility', child: Text(category.isActive ? 'Hide from app' : 'Show in app')),
                    const PopupMenuItem(value: 'link', child: Text('Copy ad link')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete category')),
                  ],
                ),
              ],
            ),
          ),
          if (isOpen) _categoryBody(category),
        ],
      ),
    );
  }

  Widget _categoryBody(AdminCatalogCategory category) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => _addSubCategory(category),
              icon: const Icon(Icons.create_new_folder_outlined, size: 18),
              label: const Text('Add sub-category'),
            ),
          ),
        ),
        if (category.subCategories.isEmpty)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text('No sub-categories yet.'),
          )
        else
          for (final sub in category.subCategories) _subCategoryTile(category, sub),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _subCategoryTile(AdminCatalogCategory category, AdminCatalogSubCategory sub) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: Text(sub.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${sub.services.length} services${_stateLabel(isActive: sub.isActive)}'),
              trailing: PopupMenuButton<String>(
                tooltip: 'Sub-category options',
                onSelected: (v) {
                  if (v == 'add') {
                    _addService(category, sub);
                  } else if (v == 'edit') {
                    _editSubCategory(sub);
                  } else if (v == 'delete') {
                    _deleteSubCategory(sub);
                  } else if (v == 'visibility') {
                    sub.isActive ? _setState('sub-categories', sub.id, isActive: false) : _show(category, sub: sub);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'add', child: Text('Add service')),
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'visibility', child: Text(sub.isActive ? 'Hide from app' : 'Show in app')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
            if (sub.services.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text('No services in this group.'),
              )
            else
              for (final service in sub.services) _serviceTile(category, sub, service),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Widget _serviceTile(AdminCatalogCategory category, AdminCatalogSubCategory sub, AdminCatalogService service) {
    // What customers really see, not only this service's own switch.
    final shown = service.isActive && sub.isActive && category.isActive;
    return ListTile(
      dense: true,
      leading: const Icon(Icons.home_repair_service_outlined, size: 20),
      title: Text(service.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${service.durationMinutes} min · ${service.priceIsStarting ? 'from ' : ''}'
        '${currencyFormat.format(service.basePrice)}'
        '${_stateLabel(isActive: shown, isPaused: service.isPaused)}',
      ),
      trailing: PopupMenuButton<String>(
        tooltip: 'Service options',
        onSelected: (v) {
          if (v == 'link') {
            _copyLink('service=${service.id}');
          } else if (v == 'edit') {
            _editService(service);
          } else if (v == 'delete') {
            _deleteService(service);
          } else if (v == 'pause') {
            _pause('services', service.id, service.name, service.pauseMessage);
          } else if (v == 'resume') {
            _setState('services', service.id, isPaused: false);
          } else if (v == 'visibility') {
            shown ? _setState('services', service.id, isActive: false) : _show(category, sub: sub, service: service);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'edit', child: Text('Edit')),
          if (!service.canPause)
            ...const <PopupMenuItem<String>>[]
          else if (service.isPaused)
            const PopupMenuItem(value: 'resume', child: Text('Resume booking'))
          else
            const PopupMenuItem(value: 'pause', child: Text('Pause booking')),
          PopupMenuItem(value: 'visibility', child: Text(shown ? 'Hide from app' : 'Show in app')),
          const PopupMenuItem(value: 'link', child: Text('Copy ad link')),
          const PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
      ),
    );
  }
}
