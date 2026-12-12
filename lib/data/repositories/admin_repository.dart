import '../../core/network/api_client.dart';

class ApiAdminRepository {
  ApiAdminRepository._();

  static final ApiAdminRepository instance = ApiAdminRepository._();

  final ApiClient _api = ApiClient.instance;

  Future<Map<String, dynamic>> getStats() async {
    final res = await _api.get('/admin/stats');
    return ApiClient.extractMap(res);
  }

  Future<List<Map<String, dynamic>>> getVerifications({
    String status = 'pending',
  }) async {
    final res = await _api.get(
      '/admin/verifications',
      queryParameters: <String, dynamic>{'status': status, 'limit': 50},
    );
    return ApiClient.extractList(res);
  }

  Future<Map<String, dynamic>> approveVerification(int srId) async {
    final res = await _api.patch('/admin/verifications/$srId/approve');
    return ApiClient.extractMap(res);
  }

  Future<Map<String, dynamic>> rejectVerification(
    int srId, {
    String? reason,
  }) async {
    final res = await _api.patch(
      '/admin/verifications/$srId/reject',
      data: <String, dynamic>{
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    return ApiClient.extractMap(res);
  }
}
