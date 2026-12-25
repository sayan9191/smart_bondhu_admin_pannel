import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartbandhu_admin/core/app_error_mapper.dart';

DioException _error(int status, dynamic data) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: data),
  );
}

void main() {
  test('shows the real reason when the server refuses', () {
    const reason = '"Wiring & Fittings" has 2 booking(s), so it cannot be deleted. Hide it instead.';
    expect(AppErrorMapper.message(_error(409, {'message': reason})), reason);
  });

  test('shows the field problem on validation errors', () {
    final data = {
      'message': 'Validation failed',
      'details': {
        'errors': [
          {'msg': 'Value error, PIN code must be 6 digits'},
        ],
      },
    };
    expect(AppErrorMapper.message(_error(422, data)), 'PIN code must be 6 digits');
  });

  test('keeps the maintenance text for server failures', () {
    expect(AppErrorMapper.message(_error(500, null)), AppErrorMapper.maintenanceMessage);
  });
}
