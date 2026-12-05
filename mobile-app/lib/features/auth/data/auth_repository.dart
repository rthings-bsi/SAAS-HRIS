import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';

class AuthRepository {
  final ApiClient _client;

  AuthRepository(this._client);

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      ApiEndpoints.login,
      data: {
        'email': email,
        'password': password,
      },
    );
    return response as Map<String, dynamic>;
  }

  Future<void> logout() async {
    await _client.post(ApiEndpoints.logout);
  }

  Future<Map<String, dynamic>> getProfile() async {
    final response = await _client.get(ApiEndpoints.me);
    return response as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> uploadProfilePhoto({
    String? filePath,
    Uint8List? fileBytes,
    String fileName = 'profile_photo.jpg',
  }) async {
    final MultipartFile multipart;
    if (filePath != null && filePath.isNotEmpty) {
      multipart = await MultipartFile.fromFile(filePath, filename: fileName);
    } else if (fileBytes != null && fileBytes.isNotEmpty) {
      multipart = MultipartFile.fromBytes(fileBytes, filename: fileName);
    } else {
      throw ArgumentError('Berkas foto profil tidak tersedia.');
    }

    final formData = FormData.fromMap({'photo': multipart});
    final response = await _client.post(
      ApiEndpoints.profilePhoto,
      data: formData,
    );
    return response as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deleteProfilePhoto() async {
    final response = await _client.delete(ApiEndpoints.profilePhoto);
    return response as Map<String, dynamic>;
  }
}
