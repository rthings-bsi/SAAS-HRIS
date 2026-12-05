import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/network/network_provider.dart';
import '../data/auth_repository.dart';

typedef ProfileImagePickerCallback = Future<XFile?> Function(
  ImageSource source,
);

final profileImagePickerProvider = Provider<ProfileImagePickerCallback>((ref) {
  final picker = ImagePicker();
  return (source) => picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return AuthRepository(client);
});

enum AuthStatus { initial, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final Map<String, dynamic>? user;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    Map<String, dynamic>? user,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  String? get role => user?['role'] as String?;
  bool get hasEmployeeProfile => user?['employee'] != null;
  bool get isAdministrator =>
      role == 'owner' ||
      role == 'hr' ||
      role == 'superadmin' ||
      role == 'super_admin' ||
      role == 'admin';
  bool get canApproveRequests =>
      role == 'owner' ||
      role == 'hr' ||
      role == 'manager' ||
      role == 'superadmin' ||
      role == 'super_admin' ||
      role == 'admin';

  String get roleLabel {
    switch (role) {
      case 'owner':
        return 'Owner / Direktur';
      case 'hr':
        return 'HR Administrator';
      case 'manager':
        return 'Manager';
      case 'superadmin':
      case 'super_admin':
      case 'admin':
        return 'Super Admin';
      case 'employee':
        return 'Karyawan';
      default:
        return role != null && role!.isNotEmpty ? role! : 'Karyawan';
    }
  }

  String get userName => user?['name'] as String? ?? 'Karyawan';
  String get userEmail => user?['email'] as String? ?? '';
  String get companyName {
    final company = user?['company'];
    if (company is Map) {
      return company['name'] as String? ?? 'Perusahaan';
    }
    return 'HR Hub Workspace';
  }

  Map<String, dynamic>? get employee =>
      user?['employee'] as Map<String, dynamic>?;
  String? get employeeNik => employee?['nik'] as String?;
  String? get departmentName {
    final raw = employee?['department_name'];
    if (raw is String && raw.isNotEmpty) return raw;
    final dept = employee?['department'];
    if (dept is Map) return dept['name'] as String?;
    return null;
  }
  String? get jobPositionName {
    final raw = employee?['job_position_name'];
    if (raw is String && raw.isNotEmpty) return raw;
    final job = employee?['job_position'] ?? employee?['jobPosition'];
    if (job is Map) return job['name'] as String?;
    return null;
  }
  String? get branchName {
    final raw = employee?['branch_name'];
    if (raw is String && raw.isNotEmpty) return raw;
    final branch = employee?['branch'];
    if (branch is Map) return branch['name'] as String?;
    return companyName;
  }
  String? get employeePhone => employee?['phone'] as String?;
  String? get bankName => employee?['bank_name'] as String?;
  String? get bankAccountNumber => employee?['bank_account_number'] as String?;
  String? get profilePhotoPath => user?['profile_photo_path'] as String?;
  String? get profilePhotoUrl {
    final rawUrl = (user?['profile_photo_url'] as String?)?.trim();
    if (rawUrl != null && rawUrl.isNotEmpty) {
      return ApiEndpoints.resolveMediaUrl(rawUrl);
    }
    final rawPath = profilePhotoPath?.trim();
    if (rawPath != null && rawPath.isNotEmpty) {
      final normalized = rawPath.startsWith('/storage/') ||
              rawPath.startsWith('http://') ||
              rawPath.startsWith('https://')
          ? rawPath
          : '/storage/${rawPath.startsWith('/') ? rawPath.substring(1) : rawPath}';
      return ApiEndpoints.resolveMediaUrl(normalized);
    }
    return null;
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  static const String userKey = 'auth_user';

  AuthNotifier(this._repository, [Ref? ref]) : super(const AuthState());

  Future<void> checkAuth() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AuthInterceptor.tokenKey);
      if (token == null || token.isEmpty) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          isLoading: false,
        );
        return;
      }

      Map<String, dynamic>? cachedUser;
      final cachedUserStr = prefs.getString(userKey);
      if (cachedUserStr != null && cachedUserStr.isNotEmpty) {
        try {
          cachedUser = jsonDecode(cachedUserStr) as Map<String, dynamic>?;
        } catch (_) {}
      }

      try {
        final profile = await _repository.getProfile();
        await prefs.setString(userKey, jsonEncode(profile));
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: profile,
          isLoading: false,
        );
      } on UnauthorizedException {
        await prefs.remove(AuthInterceptor.tokenKey);
        await prefs.remove(userKey);
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          isLoading: false,
        );
      } catch (_) {
        if (cachedUser != null) {
          state = state.copyWith(
            status: AuthStatus.authenticated,
            user: cachedUser,
            isLoading: false,
          );
        } else {
          state = state.copyWith(
            status: AuthStatus.unauthenticated,
            isLoading: false,
          );
        }
      }
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isLoading: false,
      );
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final data = await _repository.login(email: email, password: password);
      final token = (data['access_token'] ?? data['token']) as String?;

      final prefs = await SharedPreferences.getInstance();
      if (token != null && token.isNotEmpty) {
        await prefs.setString(AuthInterceptor.tokenKey, token);
      }

      final user = data['user'] as Map<String, dynamic>?;
      if (user != null) {
        await prefs.setString(userKey, jsonEncode(user));
      }

      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isLoading: false,
      );
      return true;
    } catch (e) {
      String msg = 'Gagal masuk akun. Periksa email dan kata sandi Anda.';
      if (e is ApiException) {
        if (e.errors != null && e.errors!.isNotEmpty) {
          final first = e.errors!.values.first;
          if (first is List && first.isNotEmpty) {
            msg = first.first.toString();
          } else {
            msg = first.toString();
          }
        } else {
          msg = e.message;
        }
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: msg,
      );
      return false;
    }
  }

  Future<void> refreshProfile() async {
    try {
      final profile = await _repository.getProfile();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(userKey, jsonEncode(profile));
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: profile,
      );
    } catch (_) {}
  }

  Future<String?> uploadProfilePhoto({
    String? filePath,
    Uint8List? fileBytes,
    String fileName = 'profile_photo.jpg',
  }) async {
    try {
      final updatedUser = await _repository.uploadProfilePhoto(
        filePath: filePath,
        fileBytes: fileBytes,
        fileName: fileName,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(userKey, jsonEncode(updatedUser));
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: updatedUser,
      );
      return null;
    } catch (e) {
      return _extractErrorMessage(
        e,
        fallback: 'Gagal memperbarui foto profil.',
      );
    }
  }

  Future<String?> deleteProfilePhoto() async {
    try {
      final updatedUser = await _repository.deleteProfilePhoto();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(userKey, jsonEncode(updatedUser));
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: updatedUser,
      );
      return null;
    } catch (e) {
      return _extractErrorMessage(
        e,
        fallback: 'Gagal menghapus foto profil.',
      );
    }
  }

  String _extractErrorMessage(Object error, {required String fallback}) {
    if (error is ApiException) {
      if (error.errors != null && error.errors!.isNotEmpty) {
        final first = error.errors!.values.first;
        if (first is List && first.isNotEmpty) {
          return first.first.toString();
        }
        return first.toString();
      }
      if (error.message.trim().isNotEmpty) {
        return error.message;
      }
    }
    return fallback;
  }

  Future<void> logout() async {
    try {
      await _repository.logout();
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AuthInterceptor.tokenKey);
    await prefs.remove(userKey);
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void resetAuth() {
    state = const AuthState(status: AuthStatus.unauthenticated);
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove(AuthInterceptor.tokenKey);
      prefs.remove(userKey);
    }).catchError((_) {});
  }
}

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final interceptor = ref.watch(authInterceptorProvider);
  final repo = ref.watch(authRepositoryProvider);
  final notifier = AuthNotifier(repo);
  interceptor.onUnauthorized = notifier.resetAuth;
  return notifier;
});
