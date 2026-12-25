import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/location/egypt_governorates.dart';
import '../../core/location/picked_location.dart';
import '../../core/network/realtime_service.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/provider_repository.dart';
import '../../state/account_controller.dart';

/// Craftsman Home Dashboard matching Frame-11.png (Online + Request),
/// Frame-13.png (Offline), and Frame-19.png (Online, no new request).
class ProviderHomeScreen extends StatefulWidget {
  const ProviderHomeScreen({super.key});

  @override
  State<ProviderHomeScreen> createState() => _ProviderHomeScreenState();
}

class _ProviderHomeScreenState extends State<ProviderHomeScreen> {
  bool _isOnline = false;
  int _coverageKm = 10;
  String _city = 'El-Mahmoudeya';
  double _todayEarnings = 0;
  int _completedJobsToday = 0;
  double _avgRating = 4.9;
  String _verificationStatus = 'pending';
  bool _isVerified = false;
  List<Map<String, dynamic>> _pendingRequests = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _todaySchedule = <Map<String, dynamic>>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    RealtimeService.instance.addRequestNewListener(_onRealtimeEvent);
    RealtimeService.instance.addBookingStatusListener(_onRealtimeEvent);
    RealtimeService.instance.addNotificationNewListener(_onRealtimeEvent);
  }

  @override
  void dispose() {
    RealtimeService.instance.removeRequestNewListener(_onRealtimeEvent);
    RealtimeService.instance.removeBookingStatusListener(_onRealtimeEvent);
    RealtimeService.instance.removeNotificationNewListener(_onRealtimeEvent);
    super.dispose();
  }

  void _onRealtimeEvent(Map<String, dynamic> _) {
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    try {
      final List<dynamic> results =
          await Future.wait<dynamic>(<Future<dynamic>>[
        ApiProviderRepository.instance.getDashboard(),
        ApiProviderRepository.instance.getRequests(tab: 'pending'),
      ]);
      if (!mounted) return;
      final Map<String, dynamic> dash = results[0] as Map<String, dynamic>;
      final List<Map<String, dynamic>> pending =
          results[1] as List<Map<String, dynamic>>;

      final Map<String, dynamic>? area = dash['work_area'] is Map
          ? Map<String, dynamic>.from(dash['work_area'] as Map)
          : null;
      final List<dynamic> rawSched =
          dash['today_schedule'] as List<dynamic>? ?? <dynamic>[];

      setState(() {
        _isOnline = (dash['sr_is_online'] as bool?) ?? false;
        _verificationStatus =
            (dash['sr_verification_status'] as String? ?? 'pending')
                .trim()
                .toLowerCase();
        _isVerified = (dash['is_verified'] as bool?) ??
            (_verificationStatus == 'approved' ||
                _verificationStatus == 'verified');
        _todayEarnings =
            double.tryParse((dash['today_earnings'] ?? '0').toString()) ?? 0;
        _completedJobsToday =
            (dash['completed_jobs_today'] as num?)?.toInt() ?? 0;
        _avgRating =
            double.tryParse((dash['sr_avg_rating'] ?? '4.9').toString()) ?? 4.9;
        if (area != null) {
          _city = (area['city'] as String?) ?? _city;
          _coverageKm = double.tryParse((area['radius_km'] ?? '10').toString())
                  ?.round() ??
              10;
        }
        _pendingRequests = pending;
        _todaySchedule = rawSched
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleOnline() async {
    final bool target = !_isOnline;
    try {
      final bool updated =
          await ApiProviderRepository.instance.setOnlineStatus(target);
      if (!mounted) return;
      setState(() => _isOnline = updated);
      await _loadDashboard();
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    }
  }

  Future<void> _declineTopRequest(Map<String, dynamic> req) async {
    final int? boId = (req['bo_id'] as num?)?.toInt();
    final int? seqId = (req['seq_id'] as num?)?.toInt();
    try {
      if (boId != null) {
        await ApiProviderRepository.instance
            .updateBookingStatus(boId, status: 'cancelled');
      } else if (seqId != null) {
        await ApiProviderRepository.instance.declineRequest(seqId);
      }
      if (!mounted) return;
      setState(() {
        _pendingRequests.removeWhere(
          (Map<String, dynamic> r) =>
              (boId != null && (r['bo_id'] as num?)?.toInt() == boId) ||
              (seqId != null && (r['seq_id'] as num?)?.toInt() == seqId),
        );
      });
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), isError: true);
    }
  }

  Future<void> _acceptTopRequest(Map<String, dynamic> req) async {
    final int? boId = (req['bo_id'] as num?)?.toInt();
    final int? seqId = (req['seq_id'] as num?)?.toInt();
    try {
      Map<String, dynamic>? booking;
      if (boId != null) {
        await ApiProviderRepository.instance
            .updateBookingStatus(boId, status: 'accepted');
        booking = <String, dynamic>{...req, 'bo_status': 'accepted'};
      } else if (seqId != null) {
        final Map<String, dynamic> res =
            await ApiProviderRepository.instance.acceptRequest(seqId);
        booking = res['booking'] is Map
            ? Map<String, dynamic>.from(res['booking'] as Map)
            : null;
      }
      if (!mounted) return;
      await _loadDashboard();
      if (!mounted) return;
      await Navigator.of(context)
          .pushNamed(AppRoutes.activeJob, arguments: booking);
      if (mounted) await _loadDashboard();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AccountController account = AccountController.instance;
    final bool isAr = account.locale.languageCode == 'ar';
    final String providerName = account.profile.fullName.isNotEmpty
        ? account.profile.fullName
        : 'Provider';
    final String initial =
        providerName.isNotEmpty ? providerName[0].toUpperCase() : 'P';

    final Map<String, dynamic>? topReq =
        _pendingRequests.isNotEmpty ? _pendingRequests.first : null;
    final Map<String, dynamic>? nextSched =
        _todaySchedule.isNotEmpty ? _todaySchedule.first : null;

    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _loadDashboard,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
              children: <Widget>[
                // Header row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            providerName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: <Widget>[
                              Text(
                                '${AppL10n.tr('Craftsman')} • ',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              const Icon(
                                Icons.star_rounded,
                                color: AppColors.star,
                                size: 16,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                _avgRating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        GestureDetector(
                          onTap: () => account.setLocale(
                            isAr ? const Locale('en') : const Locale('ar'),
                          ),
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF063A29),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                _MiniLang(label: 'ع', active: isAr),
                                _MiniLang(label: 'EN', active: !isAr),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: _toggleOnline,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _isOnline
                                  ? const Color(0xFF073B2A)
                                  : AppColors.declineNavy,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: _isOnline
                                    ? AppColors.primary
                                    : Colors.white24,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                if (!_isOnline)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 6),
                                    child: CircleAvatar(
                                      radius: 9,
                                      backgroundColor: Color(0xFF64748B),
                                    ),
                                  ),
                                Text(
                                  _isOnline
                                      ? AppL10n.tr('Online')
                                      : AppL10n.tr('Offline'),
                                  style: TextStyle(
                                    color: _isOnline
                                        ? AppColors.primary
                                        : Colors.white70,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (_isOnline)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 6),
                                    child: CircleAvatar(
                                      radius: 9,
                                      backgroundColor: AppColors.primary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (!_loading &&
                    !_isOnline &&
                    !_isVerified &&
                    _verificationStatus != 'approved' &&
                    _verificationStatus != 'verified' &&
                    (account.profile.srVerificationStatus?.toLowerCase() !=
                        'approved')) ...<Widget>[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2F2D15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.warning),
                    ),
                    child: Text(
                      AppL10n.pick(
                        'Verification status: $_verificationStatus. You can go online once approved by admin.',
                        'حالة التوثيق: $_verificationStatus. يمكنك استقبال الطلبات بعد الموافقة.',
                      ),
                      style:
                          const TextStyle(color: Colors.white, fontSize: 12.5),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                // Earnings + Completed Jobs Cards
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.emeraldBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              AppL10n.tr("Today's Earnings"),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              AppL10n.egpAmount(_todayEarnings.round()),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.emeraldBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              AppL10n.tr('Completed Jobs'),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '$_completedJobsToday',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Coverage bar
                GestureDetector(
                  onTap: () async {
                    final Object? res = await Navigator.of(context).pushNamed(
                      AppRoutes.workArea,
                      arguments: true,
                    );
                    if (!mounted) return;
                    if (res is PickedLocation) {
                      setState(() {
                        _coverageKm = res.radiusKm ?? _coverageKm;
                        _city = res.shortLabel;
                      });
                    } else if (res is int) {
                      setState(() => _coverageKm = res);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF062C1F),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.emeraldBorder),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.location_on_rounded,
                          color: Colors.redAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            EgyptGovernorates.findByName(_city).localizedName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          AppL10n.pick(
                            'Coverage: ${_coverageKm}km',
                            'النطاق: $_coverageKm كم',
                          ),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          AppL10n.isAr
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      AppL10n.pick('New Request', 'طلب جديد'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context)
                          .pushNamed(AppRoutes.allRequests),
                      child: Text(
                        AppL10n.pick('View All', 'عرض الكل'),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  )
                else if (topReq != null)
                  _TopPendingRequestCard(
                    request: topReq,
                    onOpenDetails: () async {
                      await Navigator.of(context).pushNamed(
                        AppRoutes.activeJob,
                        arguments: <String, dynamic>{
                          ...topReq,
                          'bo_status': 'pending',
                        },
                      );
                      if (mounted) await _loadDashboard();
                    },
                    onDecline: () => _declineTopRequest(topReq),
                    onAccept: () => _acceptTopRequest(topReq),
                  )
                else if (!_isOnline)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06281D),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: <Widget>[
                        const Icon(
                          Icons.nightlight_round,
                          color: Color(0xFFFDE047),
                          size: 46,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          AppL10n.pick(
                            'You are currently offline',
                            'أنت غير متصل حالياً',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppL10n.pick(
                            'Switch to "Online" to start receiving\nnew job requests in your area.',
                            'حوّل حالتك إلى "متصل" لبدء استقبال\nطلبات العمل الجديدة في منطقتك.',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.68),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldCard,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Center(
                      child: Text(
                        AppL10n.pick(
                          'No pending requests right now.',
                          'لا توجد طلبات جديدة حالياً.',
                        ),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                const SizedBox(height: 22),
                Text(
                  AppL10n.pick("Today's Schedule", 'جدول اليوم'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (nextSched == null)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.emeraldBorder),
                    ),
                    child: Center(
                      child: Text(
                        AppL10n.pick(
                          'No active bookings scheduled today.',
                          'لا توجد حجوزات مجدولة اليوم.',
                        ),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () async {
                      await Navigator.of(context).pushNamed(
                        AppRoutes.activeJob,
                        arguments: nextSched,
                      );
                      if (mounted) await _loadDashboard();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldCard,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.emeraldBorder),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '${nextSched['u_f_name'] ?? ''} ${nextSched['u_l_name'] ?? ''}'
                                      .replaceAll(' -', '')
                                      .trim(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  AppL10n.tr(
                                    (nextSched['se_name'] as String?) ??
                                        'Service',
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  AppL10n.tr(
                                    (nextSched['bo_status'] as String? ??
                                        'accepted'),
                                  ).toUpperCase(),
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopPendingRequestCard extends StatelessWidget {
  const _TopPendingRequestCard({
    required this.request,
    required this.onOpenDetails,
    required this.onDecline,
    required this.onAccept,
  });

  final Map<String, dynamic> request;
  final VoidCallback onOpenDetails;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final String f = (request['u_f_name'] as String? ?? '').trim();
    final String rawL = (request['u_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String client = '$f $l'.trim();
    final String initial = client.isNotEmpty ? client[0].toUpperCase() : 'C';
    final String serviceName = (request['se_name'] as String?) ?? 'Service';
    final String rawCity = (request['ad_city'] as String?) ??
        (request['ad_area'] as String?) ??
        '';
    final String governorate = rawCity.isNotEmpty
        ? EgyptGovernorates.findByName(rawCity).localizedName
        : AppL10n.pick('Cairo', 'القاهرة');
    final double budget = double.tryParse(
          (request['seq_budget_max'] ?? request['seq_budget_min'] ?? '250')
              .toString(),
        ) ??
        250;
    final String desc =
        (request['seq_description'] as String?) ?? 'Service request';

    return GestureDetector(
      onTap: onOpenDetails,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF062D20),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.primary, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF0F4C37),
                  child: Text(
                    initial,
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
                      Text(
                        client.isNotEmpty
                            ? client
                            : AppL10n.pick('Client', 'العميل'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${AppL10n.tr(serviceName)} • $governorate',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    AppL10n.egpAmount(budget.round()),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0B4230),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '"$desc"',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: onDecline,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.declineNavy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        AppL10n.tr('Decline'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: onAccept,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: const Color(0xFF052E20),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        AppL10n.tr('Accept'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniLang extends StatelessWidget {
  const _MiniLang({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: active ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? const Color(0xFF063A29) : Colors.white70,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
