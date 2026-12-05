import 'package:flutter/foundation.dart';

class ApiEndpoints {
  ApiEndpoints._();

  static const String _definedBaseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: '',
  );

  static const String defaultLocalhostUrl = 'http://127.0.0.1:8000/api/v1';
  static const String defaultEmulatorUrl = 'http://10.0.2.2:8000/api/v1';

  // Android emulator maps host loopback to 10.0.2.2; web, iOS simulator, and desktop use 127.0.0.1.
  static String get baseUrl => resolveBaseUrl(
        definedBaseUrl: _definedBaseUrl,
        isWeb: kIsWeb,
        platform: defaultTargetPlatform,
      );

  static String resolveBaseUrl({
    required String definedBaseUrl,
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    final override = definedBaseUrl.trim();
    if (override.isNotEmpty) {
      return override.endsWith('/')
          ? override.substring(0, override.length - 1)
          : override;
    }

    if (!isWeb && platform == TargetPlatform.android) {
      return defaultEmulatorUrl;
    }

    return defaultLocalhostUrl;
  }

  // Auth
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String profilePhoto = '/auth/profile-photo';

  static String? resolveMediaUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final apiUri = Uri.tryParse(baseUrl);
    if (apiUri != null && apiUri.hasScheme && apiUri.host.isNotEmpty) {
      final origin =
          '${apiUri.scheme}://${apiUri.host}${apiUri.hasPort ? ':${apiUri.port}' : ''}';
      final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
      return '$origin$normalizedPath';
    }
    return trimmed;
  }

  // Attendance
  static const String attendanceToday = '/attendance/today';
  static const String attendanceClockIn = '/attendance/clock-in';
  static const String attendanceClockOut = '/attendance/clock-out';
  static const String attendanceHistory = '/attendance/history';
  static const String attendanceRecap = '/attendance/recap';

  // Leave
  static const String leaveTypes = '/leaves/types';
  static const String leaveBalance = '/leaves/balance';
  static const String leaveMyRequests = '/leaves/my-requests';
  static const String leaveRequest = '/leaves/request';
  static const String leaveApprovals = '/leaves/approvals';
  static String leaveAction(int id) => '/leaves/$id/action';

  // Overtime
  static const String myOvertimeRequests = '/overtime/my-requests';
  static const String applyOvertime = '/overtime/request';
  static const String overtimeApprovals = '/overtime/approvals';
  static String overtimeAction(int id) => '/overtime/approvals/$id/action';
  static String cancelOvertime(int id) => '/overtime/requests/$id/cancel';
  static String updateOvertime(int id) => '/overtime/requests/$id';
  static String updateOvertimeMultipart(int id) => '/overtime/requests/$id/update';

  // Payroll
  static const String payrollMySlips = '/payroll/my-slips';
  static String payrollMySlipDownload(int id) => '/payroll/my-slips/$id/download';

  // Notifications
  static const String notifications = '/notifications';
  static const String notificationUnreadCount = '/notifications/unread-count';
  static String notificationMarkAsRead(int id) => '/notifications/$id/read';
  static const String notificationMarkAllRead = '/notifications/read-all';
  static String notificationDelete(int id) => '/notifications/$id';
}
