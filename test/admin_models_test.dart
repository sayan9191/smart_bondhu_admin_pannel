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

  test('a booking says what is counted, not always workers', () {
    String text(String service, int quantity) => AdminBooking.fromJson({
      'id': 'b',
      'booking_number': 'SB1',
      'service_name': service,
      'scheduled_at': '2026-12-29T04:30:00Z',
      'status': 'confirmed',
      'total_amount': '100.00',
      'created_at': '2026-12-28T04:30:00Z',
      'quantity': quantity,
    }).quantityText;
    expect(text('BIKE WASH', 3), '3 bikes');
    expect(text('Premium Deep Cleaning', 2), '2 cars');
    expect(text('COCONUT HARVESTING', 1), '1 tree');
    expect(text('Airport Pickup / Drop', 2), '2 drivers');
    expect(text('PER HOUR EXTRA', 2), '2 hours');
    expect(text('1-3 PERSONS', 2), '2 cooks');
    expect(text('Helper – 1 Hour', 2), '2 helpers');
    expect(text('Washing Machine Repair', 2), '2 workers');
  });

  test('stopping all booking is only offered when the server can do it', () {
    expect(AppSettings.fromJson(const {}).canPauseBooking, isFalse);
    expect(AppSettings.fromJson(const {'booking_paused': false}).copyWith(bookingPaused: true).canPauseBooking, isTrue);
  });
}
