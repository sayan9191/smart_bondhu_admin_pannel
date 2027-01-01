import 'package:flutter/material.dart';
import 'package:smartbandhu_admin/core/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

/// A phone number with a call icon. A tap opens the dial pad with the number filled in.
class CallButton extends StatelessWidget {
  const CallButton({super.key, required this.phone});

  final String phone;

  /// Customers are saved with 10 digits; the dial pad gets the country code too.
  static String dialNumber(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (phone.trim().startsWith('+')) return '+$digits';
    if (digits.length == 10) return '+91$digits';
    if (digits.length == 12 && digits.startsWith('91')) return '+$digits';
    return digits;
  }

  /// "+91 98765 43210"
  static String displayNumber(String phone) {
    final number = dialNumber(phone);
    return RegExp(r'^\+91\d{10}$').hasMatch(number)
        ? '+91 ${number.substring(3, 8)} ${number.substring(8)}'
        : phone.trim();
  }

  Future<void> _call(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(Uri(scheme: 'tel', path: dialNumber(phone)), mode: LaunchMode.externalApplication);
    } catch (_) {
      // Told below: a tablet may have no dial pad.
    }
    if (!opened) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not open the dial pad. Please call ${displayNumber(phone)}.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Call customer',
      child: FilledButton.tonalIcon(
        onPressed: () => _call(context),
        style: FilledButton.styleFrom(
          foregroundColor: AppColors.primary,
          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        icon: const Icon(Icons.call, size: 20),
        label: Text(displayNumber(phone), style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}
