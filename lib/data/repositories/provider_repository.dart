import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';

class ApiProviderRepository {
  ApiProviderRepository._();

  static final ApiProviderRepository instance = ApiProviderRepository._();

  final ApiClient _api = ApiClient.instance;

  Future<Map<String, dynamic>> getDashboard() async {
    final res = await _api.get('/provider/dashboard');
    return ApiClient.extractMap(res);
  }

  Future<bool> setOnlineStatus(bool isOnline) async {
    final res = await _api.patch(
      '/provider/online-status',
      data: <String, dynamic>{'sr_is_online': isOnline},
    );
    final Map<String, dynamic> data = ApiClient.extractMap(res);
    return (data['sr_is_online'] as bool?) ?? isOnline;
  }

  Future<Map<String, dynamic>> saveWorkArea({
    required String city,
    String area = '',
    required double lat,
    required double lng,
    required double radiusKm,
  }) async {
    final res = await _api.put(
      '/provider/work-area',
      data: <String, dynamic>{
        'city': city,
        'area': area,
        'lat': lat,
        'lng': lng,
        'radius_km': radiusKm,
      },
    );
    return ApiClient.extractMap(res);
  }

  Future<List<Map<String, dynamic>>> saveServices(
    List<Map<String, dynamic>> services,
  ) async {
    final res = await _api.post(
      '/provider/services',
      data: <String, dynamic>{'services': services},
    );
    return ApiClient.extractList(res);
  }

  Future<Map<String, dynamic>> getDocuments() async {
    final res = await _api.get('/provider/documents');
    return ApiClient.extractMap(res);
  }

  Future<Map<String, dynamic>> uploadDocument({
    required String docType,
    XFile? file,
    Uint8List? bytes,
    String? filename,
    String? filePath,
    String? docNum,
    bool isUpdate = false,
  }) async {
    final MultipartFile multipart;
    if (file != null) {
      final Uint8List data = await file.readAsBytes();
      multipart = MultipartFile.fromBytes(
        data,
        filename: file.name.isNotEmpty ? file.name : '$docType.jpg',
      );
    } else if (bytes != null) {
      multipart = MultipartFile.fromBytes(
        bytes,
        filename: filename ?? '$docType.jpg',
      );
    } else if (filePath != null && filePath.isNotEmpty) {
      multipart = await MultipartFile.fromFile(filePath);
    } else {
      throw ArgumentError('Either file, bytes, or filePath must be provided');
    }

    final FormData formData = FormData.fromMap(<String, dynamic>{
      'pd_doc_type': docType,
      if (docNum != null && docNum.isNotEmpty) 'pd_doc_num': docNum,
      'file': multipart,
    });
    final res = await _api.postMultipart(
      isUpdate ? '/provider/documents/update' : '/provider/documents',
      formData,
    );
    return ApiClient.extractMap(res);
  }

  Future<List<Map<String, dynamic>>> getRequests({
    String tab = 'pending',
  }) async {
    final res = await _api.get(
      '/provider/requests',
      queryParameters: <String, dynamic>{'tab': tab, 'limit': 50},
    );
    return ApiClient.extractList(res);
  }

  Future<Map<String, dynamic>> getRequestDetail(int seqId) async {
    final res = await _api.get('/provider/requests/$seqId');
    return ApiClient.extractMap(res);
  }

  Future<Map<String, dynamic>> acceptRequest(int seqId) async {
    final res = await _api.post('/provider/requests/$seqId/accept');
    return ApiClient.extractMap(res);
  }

  Future<void> declineRequest(int seqId) async {
    await _api.post('/provider/requests/$seqId/decline');
  }

  Future<Map<String, dynamic>> submitOffer({
    required int seqId,
    required double price,
    int? estimatedMinutes,
    String? message,
  }) async {
    final res = await _api.post(
      '/provider/offers',
      data: <String, dynamic>{
        'seq_id': seqId,
        'pr_price': price,
        if (estimatedMinutes != null) 'pr_estimated': estimatedMinutes,
        if (message != null && message.isNotEmpty) 'pr_message': message,
      },
    );
    return ApiClient.extractMap(res);
  }

  Future<Map<String, dynamic>> updateBookingStatus(
    int boId, {
    required String status,
    String? reason,
  }) async {
    final res = await _api.patch(
      '/bookings/$boId/status',
      data: <String, dynamic>{
        'status': status,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    return ApiClient.extractMap(res);
  }

  Future<Map<String, dynamic>> completeBooking(
    int boId, {
    required String proofPhotoPath,
    double extraAmount = 0,
    String? extraNotes,
    String? receiptPhotoPath,
    String paymentMethod = 'cash',
  }) async {
    final FormData formData = FormData.fromMap(<String, dynamic>{
      'proof_photo': await MultipartFile.fromFile(proofPhotoPath),
      if (receiptPhotoPath != null)
        'receipt_photo': await MultipartFile.fromFile(receiptPhotoPath),
      'extra_amount': extraAmount,
      if (extraNotes != null && extraNotes.isNotEmpty)
        'extra_notes': extraNotes,
      'payment_method': paymentMethod,
    });
    final res = await _api.postMultipart('/bookings/$boId/complete', formData);
    return ApiClient.extractMap(res);
  }

  Future<Map<String, dynamic>> getWallet() async {
    final res = await _api.get(
      '/provider/wallet',
      queryParameters: <String, dynamic>{'limit': 30},
    );
    return ApiClient.extractMap(res);
  }

  Future<List<Map<String, dynamic>>> getVerifiedJobs() async {
    final res = await _api.get('/provider/verified-jobs');
    return ApiClient.extractList(res);
  }

  Future<List<String>> getPortfolio() async {
    final res = await _api.get('/provider/portfolio');
    final Map<String, dynamic> data = ApiClient.extractMap(res);
    return (data['photo_keys'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic e) => e.toString())
        .toList();
  }

  Future<String> uploadPortfolioPhoto(XFile file) async {
    final Uint8List data = await file.readAsBytes();
    final String name =
        file.name.isNotEmpty ? file.name : 'portfolio.jpg';
    final FormData formData = FormData.fromMap(<String, dynamic>{
      'folder': 'portfolio',
      'file': MultipartFile.fromBytes(data, filename: name),
    });
    final res = await _api.postMultipart('/uploads', formData);
    final Map<String, dynamic> map = ApiClient.extractMap(res);
    return map['file_key'] as String? ?? '';
  }

  Future<void> savePortfolio(List<String> photoKeys) async {
    await _api.put(
      '/provider/portfolio',
      data: <String, dynamic>{'photo_keys': photoKeys},
    );
  }
}
