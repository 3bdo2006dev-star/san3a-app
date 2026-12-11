import '../../core/network/api_client.dart';
import '../models/ai_models.dart';

class ApiAiRepository {
  ApiAiRepository._();

  static final ApiAiRepository instance = ApiAiRepository._();

  Future<AiQuote> getQuote({
    String? serviceType,
    int? seId,
    int? scId,
    String? serviceName,
    String pricingType = 'fixed',
    double complexityFactor = 1.0,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{
      if (serviceType != null && serviceType.isNotEmpty)
        'service_type': serviceType,
      if (seId != null) 'se_id': seId,
      if (scId != null) 'sc_id': scId,
      if (serviceName != null && serviceName.isNotEmpty)
        'service_name': serviceName,
      'pricing_type': pricingType,
      'complexity_factor': complexityFactor,
    };

    final dynamic resp = await ApiClient.instance.post('/ai/quote', data: body);
    return AiQuote.fromJson(ApiClient.extractMap(resp));
  }

  Future<AiDiagnosisResult> diagnose({
    required String problemText,
    String? governorate,
    String? city,
    String? area,
    int topK = 5,
  }) async {
    final dynamic resp = await ApiClient.instance.post(
      '/ai/diagnose',
      data: <String, dynamic>{
        'problem_text': problemText.trim(),
        if (governorate != null && governorate.trim().isNotEmpty)
          'governorate': governorate.trim(),
        if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
        if (area != null && area.trim().isNotEmpty) 'area': area.trim(),
        'top_k': topK,
      },
    );
    return AiDiagnosisResult.fromJson(ApiClient.extractMap(resp));
  }

  Future<List<AiRecommendedTechnician>> recommend({
    String? serviceType,
    int? seId,
    int? scId,
    String? serviceName,
    String? governorate,
    String? city,
    String? area,
    double? predictedPrice,
    int topK = 5,
  }) async {
    final dynamic resp = await ApiClient.instance.post(
      '/ai/recommend',
      data: <String, dynamic>{
        if (serviceType != null && serviceType.isNotEmpty)
          'service_type': serviceType,
        if (seId != null) 'se_id': seId,
        if (scId != null) 'sc_id': scId,
        if (serviceName != null && serviceName.isNotEmpty)
          'service_name': serviceName,
        if (governorate != null && governorate.trim().isNotEmpty)
          'governorate': governorate.trim(),
        if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
        if (area != null && area.trim().isNotEmpty) 'area': area.trim(),
        if (predictedPrice != null) 'predicted_price': predictedPrice,
        'top_k': topK,
      },
    );
    final Map<String, dynamic> map = ApiClient.extractMap(resp);
    final List<dynamic> list =
        (map['recommendations'] as List<dynamic>?) ?? <dynamic>[];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AiRecommendedTechnician.fromJson)
        .toList();
  }
}
