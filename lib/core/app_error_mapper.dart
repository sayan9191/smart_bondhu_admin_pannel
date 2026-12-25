import 'package:dio/dio.dart';

class AppErrorMapper {
  AppErrorMapper._();

  static const maintenanceTitle = 'Under maintenance';
  static const maintenanceMessage =
      'Admin dashboard is temporarily unavailable. Please try again in a few minutes.';

  static const offlineMessage = 'No internet connection. Check your network and try again.';

  /// The server's own reason when it gives one (for example why a service
  /// cannot be deleted). The maintenance text is only for real server failures.
  static String message(dynamic error) {
    if (error is DioException) {
      if (_isOffline(error)) return offlineMessage;
      final status = error.response?.statusCode;
      if (status == null || status >= 500) return maintenanceMessage;
      return _serverReason(error.response?.data) ?? 'Request failed (error $status). Please try again.';
    }
    final text = error.toString();
    if (text.contains('SocketException') || text.contains('Connection refused')) {
      return offlineMessage;
    }
    return maintenanceMessage;
  }

  static String? _serverReason(dynamic data) {
    if (data is! Map) return null;
    // Field errors: show the first one, e.g. "PIN code must be 6 digits".
    final details = data['details'];
    if (details is Map && details['errors'] is List && (details['errors'] as List).isNotEmpty) {
      final first = (details['errors'] as List).first;
      if (first is Map && first['msg'] is String) {
        return (first['msg'] as String).replaceFirst('Value error, ', '');
      }
    }
    final message = data['message'];
    return message is String && message.isNotEmpty ? message : null;
  }

  static bool _isOffline(DioException error) =>
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.connectionError;
}
