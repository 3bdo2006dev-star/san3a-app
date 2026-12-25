import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/location/egypt_governorates.dart';
import '../../core/network/api_config.dart';
import '../../core/network/token_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../state/account_controller.dart';
import 'admin_login_screen.dart';

/// Route: AppRoutes.adminDashboard ('/admin/dashboard')
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _statusTab = 'pending';
  bool _loading = true;
  Map<String, dynamic> _stats = <String, dynamic>{};
  List<Map<String, dynamic>> _items = <Map<String, dynamic>>[];
  String? _accessToken;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final String? token = await TokenStorage.instance.getAccessToken();
      Map<String, dynamic> stats = _stats;
      List<Map<String, dynamic>> items = _items;
      String? errorMsg;

      try {
        stats = await ApiAdminRepository.instance.getStats();
      } catch (e) {
        errorMsg = e.toString();
      }

      try {
        items = await ApiAdminRepository.instance
            .getVerifications(status: _statusTab);
      } catch (e) {
        errorMsg ??= e.toString();
      }

      if (!mounted) return;
      setState(() {
        _accessToken = token;
        _stats = stats;
        _items = items;
        _loading = false;
      });
      if (errorMsg != null) {
        showMessage(context, errorMsg, isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMessage(context, e.toString(), isError: true);
    }
  }

  Future<void> _approve(int srId) async {
    try {
      await ApiAdminRepository.instance.approveVerification(srId);
      if (!mounted) return;
      showMessage(
        context,
        AppL10n.pick('Craftsman approved!', 'تم اعتماد الحرفي بنجاح!'),
      );
      await _loadData();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), isError: true);
    }
  }

  Future<void> _reject(int srId) async {
    final TextEditingController reasonCtrl = TextEditingController();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: const Color(0xFF062C1F),
        title: Text(
          AppL10n.pick('Reject Verification', 'رفض التوثيق'),
          style: const TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: reasonCtrl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: AppL10n.pick(
              'Reason (optional)...',
              'السبب (اختياري)...',
            ),
            hintStyle: const TextStyle(color: Colors.white54),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppL10n.tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: Text(AppL10n.pick('Reject', 'رفض')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiAdminRepository.instance.rejectVerification(
        srId,
        reason: reasonCtrl.text,
      );
      if (!mounted) return;
      showMessage(
        context,
        AppL10n.pick('Verification rejected', 'تم رفض التوثيق'),
      );
      await _loadData();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), isError: true);
    }
  }

  void _openDocPreview(String title, String url) {
    final String fullUrl = ApiConfig.resolveMediaUrl(url);
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => Dialog(
        backgroundColor: const Color(0xFF052218),
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.65,
              ),
              child: InteractiveViewer(
                child: Image.network(
                  fullUrl,
                  headers: _accessToken != null
                      ? <String, String>{
                          'Authorization': 'Bearer $_accessToken',
                        }
                      : null,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      AppL10n.pick(
                        'Unable to load document image',
                        'تعذر تحميل صورة المستند',
                      ),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _logout() async {
    final NavigatorState nav = Navigator.of(context);
    await ApiAuthRepository.instance.logout();
    AccountController.instance.clearSession();
    nav.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AdminLoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AccountController account = AccountController.instance;
    final bool isAr = account.locale.languageCode == 'ar';

    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _loadData,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.primary,
                      child: Icon(
                        Icons.admin_panel_settings_rounded,
                        color: Color(0xFF052E20),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            AppL10n.pick(
                                'Admin Dashboard', 'لوحة تحكم الإدارة'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            AppL10n.pick(
                              'Craftsman Verifications',
                              'مراجعة توثيق الحرفيين',
                            ),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => account.setLocale(
                        isAr ? const Locale('en') : const Locale('ar'),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF063A29),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.primary),
                        ),
                        child: Text(
                          isAr ? 'EN' : 'ع',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _logout,
                      tooltip: AppL10n.tr('Log out'),
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // KPI Cards
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.65,
                  children: <Widget>[
                    _KpiCard(
                      label:
                          AppL10n.pick('Pending Approvals', 'بانتظار الموافقة'),
                      value: '${_stats['pending_verifications'] ?? 0}',
                      color: AppColors.warning,
                    ),
                    _KpiCard(
                      label: AppL10n.pick('Total Craftsmen', 'إجمالي الحرفيين'),
                      value: '${_stats['total_craftsmen'] ?? 0}',
                      color: AppColors.primary,
                    ),
                    _KpiCard(
                      label: AppL10n.pick('Total Customers', 'إجمالي العملاء'),
                      value: '${_stats['total_customers'] ?? 0}',
                      color: const Color(0xFF38BDF8),
                    ),
                    _KpiCard(
                      label: AppL10n.pick('Total Bookings', 'إجمالي الحجوزات'),
                      value: '${_stats['total_bookings'] ?? 0}',
                      color: const Color(0xFFA78BFA),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Filter Tabs
                Row(
                  children: <Widget>[
                    _FilterTab(
                      label: AppL10n.tr('Pending'),
                      active: _statusTab == 'pending',
                      onTap: () {
                        setState(() => _statusTab = 'pending');
                        _loadData();
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterTab(
                      label: AppL10n.pick('Approved', 'مقبول'),
                      active: _statusTab == 'approved',
                      onTap: () {
                        setState(() => _statusTab = 'approved');
                        _loadData();
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterTab(
                      label: AppL10n.pick('Rejected', 'مرفوض'),
                      active: _statusTab == 'rejected',
                      onTap: () {
                        setState(() => _statusTab = 'rejected');
                        _loadData();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_loading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_items.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.emeraldBorder),
                    ),
                    child: Center(
                      child: Text(
                        AppL10n.pick(
                          'No craftsmen in this status.',
                          'لا يوجد حرفيون في هذه الحالة.',
                        ),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  )
                else
                  ..._items.map((Map<String, dynamic> item) {
                    final int srId = (item['sr_id'] as num).toInt();
                    final String f = (item['u_f_name'] as String? ?? '').trim();
                    final String l = (item['u_l_name'] as String? ?? '').trim();
                    final String name = '$f ${l == '-' ? '' : l}'.trim();
                    final String phone = (item['u_phone'] as String?) ?? '';
                    final String specialty =
                        (item['specialty'] as String?) ?? 'Craftsman';
                    final String govRaw =
                        (item['governorate'] as String?) ?? 'Beheira';
                    final String gov =
                        EgyptGovernorates.findByName(govRaw).localizedName;
                    final List<dynamic> docs =
                        item['documents'] as List<dynamic>? ?? <dynamic>[];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF062C1F),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.emeraldBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: AppColors.primary,
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'C',
                                  style: const TextStyle(
                                    color: Color(0xFF052E20),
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
                                      name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${AppL10n.tr(specialty)} • $gov',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (phone.isNotEmpty)
                                      Text(
                                        phone,
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 12,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (docs.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: docs.map((dynamic d) {
                                final Map<String, dynamic> doc =
                                    Map<String, dynamic>.from(d as Map);
                                final String type =
                                    (doc['pd_doc_type'] as String?) ?? 'doc';
                                final String url =
                                    (doc['pd_file_url'] as String?) ?? '';
                                final String label = type == 'national_id_front'
                                    ? AppL10n.pick('Front ID', 'أمام البطاقة')
                                    : type == 'national_id_back'
                                        ? AppL10n.pick('Back ID', 'خلف البطاقة')
                                        : AppL10n.pick('Selfie', 'السيلفي');
                                return InkWell(
                                  onTap: () => _openDocPreview(label, url),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0A4330),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.emeraldBorder,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        const Icon(
                                          Icons.image_outlined,
                                          size: 16,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          label,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                          if (_statusTab == 'pending') ...<Widget>[
                            const SizedBox(height: 14),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _reject(srId),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFFEF4444),
                                      side: const BorderSide(
                                        color: Color(0xFFEF4444),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Text(AppL10n.pick('Reject', 'رفض')),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => _approve(srId),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: const Color(0xFF052E20),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Text(
                                      AppL10n.pick('Approve', 'موافقة'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF062C1F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.emeraldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : const Color(0xFF062C1F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? AppColors.primary : AppColors.emeraldBorder,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: active ? const Color(0xFF052E20) : Colors.white70,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
