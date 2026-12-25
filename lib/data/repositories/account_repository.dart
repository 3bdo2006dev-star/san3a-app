import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';
import '../models/account_models.dart';

class ApiAccountRepository {
  ApiAccountRepository._();

  static final ApiAccountRepository instance = ApiAccountRepository._();

  final ApiClient _api = ApiClient.instance;

  Future<UserProfile> getMe() async {
    final res = await _api.get('/users/me');
    return UserProfile.fromUserJson(ApiClient.extractMap(res));
  }

  Future<UserProfile> updateMe({
    String? fullName,
    String? phone,
    String? email,
  }) async {
    final res = await _api.patch(
      '/users/me',
      data: <String, dynamic>{
        if (fullName != null && fullName.trim().isNotEmpty)
          'full_name': fullName.trim(),
        if (phone != null) 'phone': phone.trim().isEmpty ? null : phone.trim(),
        if (email != null) 'email': email.trim().isEmpty ? null : email.trim(),
      },
    );
    return UserProfile.fromUserJson(ApiClient.extractMap(res));
  }

  Future<String> uploadAvatar(XFile file) async {
    final Uint8List bytes = await file.readAsBytes();
    final String name =
        file.name.isNotEmpty ? file.name : 'avatar.jpg';
    final FormData formData = FormData.fromMap(<String, dynamic>{
      'avatar': MultipartFile.fromBytes(bytes, filename: name),
    });
    final res = await _api.postMultipart('/users/me/avatar', formData);
    final Map<String, dynamic> data = ApiClient.extractMap(res);
    return data['u_profile_image'] as String? ?? '';
  }

  Future<List<SavedAddress>> getAddresses() async {
    final res = await _api.get('/addresses');
    return ApiClient.extractList(res)
        .map((Map<String, dynamic> r) => SavedAddress.fromJson(r))
        .toList();
  }

  Future<SavedAddress> createAddress({
    required String label,
    required String addressLine,
    required String area,
    required String city,
    double? lat,
    double? lng,
  }) async {
    final res = await _api.post(
      '/addresses',
      data: <String, dynamic>{
        'ad_label': label,
        'ad_address_line': addressLine,
        'ad_area': area,
        'ad_city': city,
        if (lat != null) 'ad_latitude': lat,
        if (lng != null) 'ad_longitude': lng,
      },
    );
    return SavedAddress.fromJson(ApiClient.extractMap(res));
  }

  Future<void> deleteAddress(int adId) async {
    await _api.delete('/addresses/$adId');
  }

  Future<List<SavedProvider>> getFavorites() async {
    final res = await _api.get('/favorites');
    return ApiClient.extractList(res)
        .map((Map<String, dynamic> r) => SavedProvider.fromJson(r))
        .toList();
  }

  Future<void> addFavorite(int prsId) async {
    await _api.post('/favorites/$prsId');
  }

  Future<void> removeFavorite(int prsId) async {
    await _api.delete('/favorites/$prsId');
  }
}
