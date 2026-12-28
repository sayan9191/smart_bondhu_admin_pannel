import 'package:flutter_test/flutter_test.dart';
import 'package:smartbandhu_admin/data/models/admin_models.dart';

void main() {
  test('visit times are shown in the phone\'s own time, not UTC', () {
    final booking = AdminBooking.fromJson(const {
      'id': 'b',
      'booking_number': 'SB1',
      'customer_name': 'A',
      'customer_email': null,
      'customer_phone': null,
      'service_name': 'Fan',
      'address_summary': null,
      'scheduled_at': '2026-12-29T04:30:00Z',
      'status': 'confirmed',
      'total_amount': '100.00',
      'created_at': '2026-12-28T04:30:00Z',
    });
    expect(booking.scheduledAt.isUtc, isFalse);
    expect(booking.createdAt.isUtc, isFalse);
    expect(booking.scheduledAt.toUtc(), DateTime.utc(2026, 12, 29, 4, 30));
  });

  test('stopping all booking is only offered when the server can do it', () {
    expect(AppSettings.fromJson(const {}).canPauseBooking, isFalse);
    expect(AppSettings.fromJson(const {'booking_paused': false}).copyWith(bookingPaused: true).canPauseBooking, isTrue);
  });
}
