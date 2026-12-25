import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/data/admin_api.dart';
import 'package:smartbandhu_admin/features/areas/areas_page.dart';
import 'package:smartbandhu_admin/features/bookings/bookings_page.dart';
import 'package:smartbandhu_admin/features/catalog/catalog_page.dart';
import 'package:smartbandhu_admin/features/coupons/coupons_page.dart';
import 'package:smartbandhu_admin/features/control/control_page.dart';
import 'package:smartbandhu_admin/features/dashboard/dashboard_page.dart';
import 'package:smartbandhu_admin/features/users/users_page.dart';

class AdminShellPage extends StatefulWidget {
  const AdminShellPage({super.key, required this.api, required this.onLogout});

  final AdminApi api;
  final VoidCallback onLogout;

  @override
  State<AdminShellPage> createState() => _AdminShellPageState();
}

class _AdminShellPageState extends State<AdminShellPage> {
  int _index = 0;
  final _builtPages = <int, Widget>{};

  Widget _pageForIndex(int index) {
    return _builtPages.putIfAbsent(index, () {
      switch (index) {
        case 0:
          return DashboardPage(key: const PageStorageKey('dashboard'), api: widget.api);
        case 1:
          return CatalogPage(key: const PageStorageKey('catalog'), api: widget.api);
        case 2:
          return BookingsPage(key: const PageStorageKey('bookings'), api: widget.api);
        case 3:
          return UsersPage(key: const PageStorageKey('users'), api: widget.api);
        case 4:
          return ControlPage(key: const PageStorageKey('control'), api: widget.api);
        case 6:
          return AreasPage(key: const PageStorageKey('areas'), api: widget.api);
        default:
          return CouponsPage(key: const PageStorageKey('coupons'), api: widget.api);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Text(
                'SB',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'SmartBondhu Admin',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(tooltip: 'Log out', onPressed: widget.onLogout, icon: const Icon(Icons.logout_rounded)),
        ],
      ),
      body: _pageForIndex(_index),
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 62,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavIcon(
                index: 0,
                current: _index,
                icon: Icons.dashboard_outlined,
                activeIcon: Icons.dashboard,
                label: 'Home',
                onTap: () => setState(() => _index = 0),
              ),
              _NavIcon(
                index: 1,
                current: _index,
                icon: Icons.category_outlined,
                activeIcon: Icons.category,
                label: 'Catalog',
                onTap: () => setState(() => _index = 1),
              ),
              _NavIcon(
                index: 2,
                current: _index,
                icon: Icons.event_note_outlined,
                activeIcon: Icons.event_note,
                label: 'Bookings',
                onTap: () => setState(() => _index = 2),
              ),
              _NavIcon(
                index: 6,
                current: _index,
                icon: Icons.location_on_outlined,
                activeIcon: Icons.location_on,
                label: 'Areas',
                onTap: () => setState(() => _index = 6),
              ),
              _NavIcon(
                index: 3,
                current: _index,
                icon: Icons.people_outline,
                activeIcon: Icons.people,
                label: 'Users',
                onTap: () => setState(() => _index = 3),
              ),
              _NavIcon(
                index: 4,
                current: _index,
                icon: Icons.tune_outlined,
                activeIcon: Icons.tune,
                label: 'Settings',
                onTap: () => setState(() => _index = 4),
              ),
              _NavIcon(
                index: 5,
                current: _index,
                icon: Icons.local_offer_outlined,
                activeIcon: Icons.local_offer,
                label: 'Offers',
                onTap: () => setState(() => _index = 5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.index,
    required this.current,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.onTap,
  });

  final int index;
  final int current;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selected = index == current;
    // Shares the width so all seven icons fit on small phones.
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? activeIcon : icon,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
