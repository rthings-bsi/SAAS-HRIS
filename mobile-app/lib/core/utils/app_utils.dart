import 'dart:io';

import 'package:flutter/widgets.dart';

import '../network/api_exception.dart';

List<dynamic> extractDataList(dynamic response, {String? extraKey}) {
  if (response is List) return response;
  if (response is Map) {
    final dataField = response['data'];
    if (dataField is List) return dataField;
    if (dataField is Map && dataField['data'] is List) {
      return dataField['data'] as List<dynamic>;
    }
    if (extraKey != null && response[extraKey] is List) {
      return response[extraKey] as List<dynamic>;
    }
  }
  return const [];
}

String extractInitials(String name, {String fallback = 'KR'}) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return fallback;
  if (parts.length == 1) {
    final first = parts.first;
    return first.substring(0, first.length >= 2 ? 2 : 1).toUpperCase();
  }
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

bool get isTestEnvironment {
  try {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return true;
  } catch (_) {}
  return WidgetsBinding.instance.runtimeType
      .toString()
      .toLowerCase()
      .contains('test');
}

String formatApiError(Object error) {
  if (error is ApiException) return error.userFriendlyMessage;
  return error.toString().replaceFirst('Exception: ', '');
}
