import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';

class ApiSupportRepository {
  ApiSupportRepository._();

  static final ApiSupportRepository instance = ApiSupportRepository._();

  final ApiClient _api = ApiClient.instance;

  Future<String> uploadAttachment(
    String filePath, {
    XFile? file,
    Uint8List? bytes,
    String folder = 'complaints',
  }) async {
    final MultipartFile multipart;
    if (file != null) {
      final Uint8List data = await file.readAsBytes();
      multipart = MultipartFile.fromBytes(
        data,
        filename: file.name.isNotEmpty ? file.name : 'attachment.jpg',
      );
    } else if (bytes != null) {
      multipart = MultipartFile.fromBytes(bytes, filename: 'attachment.jpg');
    } else {
      multipart = await MultipartFile.fromFile(filePath);
    }
    final FormData formData = FormData.fromMap(<String, dynamic>{
      'folder': folder,
      'file': multipart,
    });
    final res = await _api.postMultipart('/uploads', formData);
    final Map<String, dynamic> data = ApiClient.extractMap(res);
    return data['url'] as String? ?? '';
  }

  Future<Map<String, dynamic>> createTicket({
    required String category,
    String? subject,
    required String description,
    int? boId,
    String? attachmentUrl,
  }) async {
    final res = await _api.post(
      '/support/tickets',
      data: <String, dynamic>{
        'com_category': category,
        if (subject != null && subject.trim().isNotEmpty)
          'subject': subject.trim(),
        'com_description': description.trim(),
        if (boId != null) 'bo_id': boId,
        if (attachmentUrl != null && attachmentUrl.isNotEmpty)
          'attachment_url': attachmentUrl,
      },
    );
    return ApiClient.extractMap(res);
  }

  Future<List<Map<String, dynamic>>> getTickets() async {
    final res = await _api.get('/support/tickets');
    return ApiClient.extractList(res);
  }
}
