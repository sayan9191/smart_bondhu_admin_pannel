import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';

const _logoPath = 'assets/images/logo.png';

/// Only the round symbol of the logo, on a white circle.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(size * 0.12),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: FittedBox(
        child: ClipRect(
          // The symbol fills the top three quarters of the logo image.
          child: Align(
            alignment: const Alignment(0.04, -0.85),
            widthFactor: 0.72,
            heightFactor: 0.72,
            child: Image.asset(_logoPath, width: 400, height: 400, excludeFromSemantics: true),
          ),
        ),
      ),
    );
  }
}

/// The app name in two colours, for green backgrounds.
class BrandName extends StatelessWidget {
  const BrandName({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final [first, ...rest] = 'Smart Bondhu'.split(' ');
    return Text.rich(
      TextSpan(
        text: first,
        children: [
          TextSpan(
            text: ' ${rest.join(' ')}',
            style: const TextStyle(color: Color(0xFF95D45A)),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
        color: Colors.white,
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.2,
        shadows: const [Shadow(color: Color(0x40000000), blurRadius: 12, offset: Offset(0, 3))],
      ),
    );
  }
}

/// Soft circles behind white text on the green headers.
class GreenBackdrop extends StatelessWidget {
  const GreenBackdrop({super.key, required this.child, this.radius = 0});

  final Widget child;

  /// Rounding of the bottom corners.
  final double radius;

  @override
  Widget build(BuildContext context) {
    Widget circle(double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.05)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius)),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryDark, AppColors.primary],
          ),
        ),
        child: Stack(
          children: [
            Positioned(top: -70, right: -50, child: circle(220)),
            Positioned(bottom: -90, left: -60, child: circle(200)),
            child,
          ],
        ),
      ),
    );
  }
}

/// "ADMIN" under the app name.
class AdminBadge extends StatelessWidget {
  const AdminBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 5, 13, 5),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(99)),
      child: Text(
        'ADMIN',
        style: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w600, letterSpacing: 3),
      ),
    );
  }
}
