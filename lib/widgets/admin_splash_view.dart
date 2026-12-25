import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:smartbandhu_admin/widgets/brand_logo.dart';

/// Shown while the app starts, on the same green Android shows before it.
class AdminSplashView extends StatelessWidget {
  const AdminSplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandMark(size: 128),
                SizedBox(height: 24),
                BrandName(size: 36),
                SizedBox(height: 12),
                AdminBadge(),
                SizedBox(height: 40),
                SizedBox.square(dimension: 28, child: CircularProgressIndicator(color: Colors.white70, strokeWidth: 3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
