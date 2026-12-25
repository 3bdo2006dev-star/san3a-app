import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/network/api_exception.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/ai_models.dart';
import '../../data/models/service_item.dart';
import '../../data/repositories/ai_repository.dart';
import '../../state/account_controller.dart';

/// Interactive AI Problem Diagnosis, Cost Estimator, and Smart Technician Recommender.
class AiDiagnosisScreen extends StatefulWidget {
  const AiDiagnosisScreen({super.key, this.initialProblem});

  final String? initialProblem;

  @override
  State<AiDiagnosisScreen> createState() => _AiDiagnosisScreenState();
}

class _AiDiagnosisScreenState extends State<AiDiagnosisScreen> {
  final TextEditingController _problemCtrl = TextEditingController();
  final TextEditingController _areaCtrl = TextEditingController();
  bool _loading = false;
  String? _error;
  AiDiagnosisResult? _result;

  static const List<Map<String, String>> _samplePrompts = <Map<String, String>>[
    <String, String>{
      'en': 'Kitchen sink pipe is leaking water fast',
      'ar': 'في تسريب مية جامد من ماسورة حوض المطبخ',
    },
    <String, String>{
      'en': 'AC is running but not cooling the room',
      'ar': 'التكييف شغال بس مش بيسقع الأوضة خالص',
    },
    <String, String>{
      'en': 'Power outlet tripped breaker with a spark',
      'ar': 'فيشة الكهرباء عملت قفلة وشرارة وفصلت الأوتوماتيك',
    },
    <String, String>{
      'en': 'Bedroom wooden door lock is jammed',
      'ar': 'كالون باب الأوضة معلق والمفتاح مش بيلف',
    },
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialProblem != null &&
        widget.initialProblem!.trim().isNotEmpty) {
      _problemCtrl.text = widget.initialProblem!.trim();
    }
    final addrs = AccountController.instance.addresses;
    if (addrs.isNotEmpty) {
      _areaCtrl.text =
          addrs.first.area.isNotEmpty ? addrs.first.area : addrs.first.city;
    }
  }

  @override
  void dispose() {
    _problemCtrl.dispose();
    _areaCtrl.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final String text = _problemCtrl.text.trim();
    if (text.length < 3) {
      setState(() {
        _error = AppL10n.pick(
          'Please describe your home issue first.',
          'من فضلك اكتب وصف المشكلة أولاً.',
        );
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final AiDiagnosisResult res = await ApiAiRepository.instance.diagnose(
        problemText: text,
        governorate: _areaCtrl.text.trim().isNotEmpty
            ? _areaCtrl.text.trim()
            : 'Beheira',
        area: _areaCtrl.text.trim().isNotEmpty ? _areaCtrl.text.trim() : null,
        topK: 5,
      );
      if (!mounted) return;
      setState(() {
        _result = res;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = AppL10n.pick(
          'Could not reach AI service. Check backend connection.',
          'تعذر الاتصال بخدمة الذكاء الاصطناعي. تأكد من تشغيل السيرفر.',
        );
        _loading = false;
      });
    }
  }

  void _bookWithService(
    AiDiagnosisResult res, {
    AiRecommendedTechnician? tech,
  }) {
    final HomeService svc = res.toHomeService();
    final String serviceLabel =
        AppL10n.isAr ? res.serviceNameAr : res.serviceNameEn;
    Navigator.of(context).pushNamed(
      AppRoutes.createRequest,
      arguments: <String, Object?>{
        'service': svc,
        if (tech != null)
          'technician': tech.toTechnician(
            seId: res.seId,
            profession: serviceLabel,
          ),
        'fee': res.quote.recommendedFeeInt,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAr = AppL10n.isAr;
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppL10n.pick(
                          'AI Diagnosis & Smart Quote',
                          'التشخيص الذكي وتقدير السعر',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _buildInputCard(isAr),
                      const SizedBox(height: 14),
                      _buildQuickChips(isAr),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3F1D2B),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.redAccent.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                      if (_result != null) ...<Widget>[
                        const SizedBox(height: 18),
                        _buildDiagnosisCard(_result!, isAr),
                        const SizedBox(height: 14),
                        _buildQuoteCard(_result!, isAr),
                        const SizedBox(height: 16),
                        _buildRecommendationsSection(_result!, isAr),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputCard(bool isAr) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.emeraldCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.emeraldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            AppL10n.pick(
              'Describe your problem in Arabic or English',
              'اوصف المشكلة اللي عندك بالعامية أو الإنجليزي',
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _problemCtrl,
            maxLines: 3,
            style: const TextStyle(color: Colors.white, fontSize: 14.5),
            decoration: InputDecoration(
              hintText: AppL10n.pick(
                'e.g. Water is leaking under the kitchen sink...',
                'مثال: حنفية المطبخ بتسرب مية وفيها تنقيط مستمر...',
              ),
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.45)),
              filled: true,
              fillColor: const Color(0xFF0A241E),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.emeraldBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.emeraldBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _areaCtrl,
            style: const TextStyle(color: Colors.white, fontSize: 13.5),
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.location_on_outlined,
                color: AppColors.primary,
                size: 18,
              ),
              hintText: AppL10n.pick(
                'Area / Governorate (optional, e.g. Beheira)',
                'المنطقة / المحافظة (اختياري، مثال: البحيرة)',
              ),
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.45)),
              filled: true,
              fillColor: const Color(0xFF0A241E),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.emeraldBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.emeraldBorder),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _analyze,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: const Color(0xFF052E20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF052E20),
                      ),
                    )
                  : const Icon(Icons.auto_awesome_rounded, size: 20),
              label: Text(
                _loading
                    ? AppL10n.pick('Analyzing...', 'جاري التحليل...')
                    : AppL10n.pick(
                        'Diagnose & Estimate Price',
                        'تشخيص وحساب التكلفة',
                      ),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChips(bool isAr) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _samplePrompts.map((Map<String, String> item) {
        final String label = isAr ? item['ar']! : item['en']!;
        return ActionChip(
          backgroundColor: const Color(0xFF10342A),
          side: const BorderSide(color: AppColors.emeraldBorder),
          label: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
          onPressed: () {
            _problemCtrl.text = label;
            _analyze();
          },
        );
      }).toList(),
    );
  }

  Widget _buildDiagnosisCard(AiDiagnosisResult res, bool isAr) {
    final String craft = isAr ? res.serviceNameAr : res.serviceNameEn;
    final String advice = isAr ? res.adviceAr : res.adviceEn;
    final int confPct = (res.confidence * 100).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.emeraldCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: res.isUrgent
              ? Colors.orangeAccent.withValues(alpha: 0.7)
              : AppColors.primary.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  craft,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$confPct% ${AppL10n.pick('Match', 'تطابق')}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
              if (res.isUrgent) ...<Widget>[
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orangeAccent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    AppL10n.pick('Urgent', 'طوارئ'),
                    style: const TextStyle(
                      color: Colors.orangeAccent,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (advice.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.tips_and_updates_rounded,
                  color: AppColors.creamCircle,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    advice,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuoteCard(AiDiagnosisResult res, bool isAr) {
    final AiQuote q = res.quote;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.emeraldCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.emeraldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                AppL10n.pick('AI Cost Estimate', 'التكلفة التقديرية'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                q.rangeLabel(isArabic: isAr),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _kvRow(
            AppL10n.pick('Expected Duration', 'المدة المتوقعة'),
            '${q.hoursLow.toStringAsFixed(1)} - ${q.hoursHigh.toStringAsFixed(1)} ${AppL10n.pick('hrs', 'ساعة')}',
          ),
          const SizedBox(height: 6),
          _kvRow(
            AppL10n.pick('Craftsman Labor', 'تكلفة المصنعية'),
            '${q.laborEgp.round()} ${AppL10n.pick('EGP', 'ج.م')}',
          ),
          const SizedBox(height: 6),
          _kvRow(
            AppL10n.pick('Platform Fee (15%)', 'رسوم المنصة (١٥٪)'),
            '${q.commissionEgp.round()} ${AppL10n.pick('EGP', 'ج.م')}',
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: () => _bookWithService(res),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: const Color(0xFF052E20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                AppL10n.pick(
                  'Book Now (${q.recommendedFeeInt} EGP Budget)',
                  'اطلب الخدمة الآن (${q.recommendedFeeInt} ج.م)',
                ),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kvRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.72),
            fontSize: 13,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendationsSection(AiDiagnosisResult res, bool isAr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          AppL10n.pick(
            'Top AI-Recommended Craftsmen',
            'أفضل الصنايعية المرشحين ليك',
          ),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (res.recommendations.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.emeraldCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.emeraldBorder),
            ),
            child: Text(
              AppL10n.pick(
                'No matching craftsmen found in this category yet. Submit an open request and nearby providers will send offers.',
                'لا يوجد صنايعية متاحون حالياً لهذا التخصص، يمكنك إرسال طلب عام لاستقبال عروض الأسعار.',
              ),
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          )
        else
          ...res.recommendations.map(
            (AiRecommendedTechnician tech) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.emeraldCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.emeraldBorder),
              ),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.18),
                    child: Text(
                      tech.technicianName.isNotEmpty
                          ? tech.technicianName[0].toUpperCase()
                          : 'S',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                tech.technicianName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.primary.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${tech.matchPercent}% ${AppL10n.pick('Fit', 'ملاءمة')}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '★ ${tech.avgRating.toStringAsFixed(1)} • ${tech.completedJobs} ${AppL10n.pick('jobs', 'عمل')} • ~${tech.avgPrice.round()} ${AppL10n.pick('EGP', 'ج.م')}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _bookWithService(res, tech: tech),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: const Color(0xFF052E20),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      AppL10n.pick('Book', 'احجز'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
