import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/provider_repository.dart';

/// Route: AppRoutes.securityIdStatus ('/provider/security-status') — matches Frame-30.png.
class SecurityIdStatusScreen extends StatefulWidget {
  const SecurityIdStatusScreen({super.key});

  @override
  State<SecurityIdStatusScreen> createState() => _SecurityIdStatusScreenState();
}

class _SecurityIdStatusScreenState extends State<SecurityIdStatusScreen> {
  bool _loading = true;
  String _overallStatus = 'pending';
  List<Map<String, dynamic>> _docs = <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final Map<String, dynamic> data =
          await ApiProviderRepository.instance.getDocuments();
      if (!mounted) return;
      final List<dynamic> rawDocs =
          data['documents'] as List<dynamic>? ?? <dynamic>[];
      setState(() {
        _overallStatus =
            (data['sr_verification_status'] as String?) ?? 'pending';
        _docs = rawDocs
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _docLabel(String type) {
    return switch (type) {
      'national_id_front' => AppL10n.pick(
          'National ID (Front)',
          'بطاقة الرقم القومي (الأمام)',
        ),
      'national_id_back' => AppL10n.pick(
          'National ID (Back)',
          'بطاقة الرقم القومي (الخلف)',
        ),
      'selfie' => AppL10n.pick(
          'Face Verification Selfie',
          'صورة سيلفي للتحقق من الوجه',
        ),
      _ => type,
    };
  }

  @override
  Widget build(BuildContext context) {
    final bool isApproved = _overallStatus == 'approved';

    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.tr('Security & ID Status'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isApproved ? AppColors.primary : AppColors.warning,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: const Color(0xFF0A4934),
                        child: Icon(
                          Icons.verified_user_rounded,
                          color: isApproved
                              ? AppColors.primary
                              : AppColors.warning,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              isApproved
                                  ? AppL10n.pick(
                                      'Account Fully Verified',
                                      'الحساب موثّق بالكامل',
                                    )
                                  : AppL10n.pick(
                                      'Verification: ${_overallStatus.toUpperCase()}',
                                      'حالة التوثيق: $_overallStatus',
                                    ),
                              style: TextStyle(
                                color: isApproved
                                    ? AppColors.primary
                                    : AppColors.warning,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isApproved
                                  ? AppL10n.pick(
                                      'Your National ID & selfie are approved.',
                                      'تمت الموافقة على بطاقة الرقم القومي وصورة السيلفي.',
                                    )
                                  : AppL10n.pick(
                                      'Documents are reviewed by the admin team.',
                                      'يتم مراجعة المستندات بواسطة فريق الإدارة.',
                                    ),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  AppL10n.pick('Submitted Documents', 'المستندات المقدمة'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                      : _docs.isEmpty
                          ? Center(
                              child: Text(
                                AppL10n.pick(
                                  'No documents submitted yet.',
                                  'لم يتم رفع مستندات بعد.',
                                ),
                                style: const TextStyle(color: Colors.white70),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _docs.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (BuildContext context, int i) {
                                final Map<String, dynamic> d = _docs[i];
                                final String type =
                                    (d['pd_doc_type'] as String?) ?? 'document';
                                final String status =
                                    (d['pd_status'] as String?) ?? 'pending';
                                return _DocRow(
                                  icon: type == 'selfie'
                                      ? Icons.camera_alt_rounded
                                      : Icons.badge_rounded,
                                  title: _docLabel(type),
                                  subtitle:
                                      (d['pd_created_at'] as String?) ?? '',
                                  status: status,
                                );
                              },
                            ),
                ),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      await Navigator.of(context)
                          .pushNamed(AppRoutes.updateDocument);
                      _load();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.declineNavy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      AppL10n.pick(
                        'Request Document Update',
                        'طلب تحديث المستند',
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DocRow extends StatelessWidget {
  const _DocRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String status;

  @override
  Widget build(BuildContext context) {
    final bool approved = status == 'approved';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.emeraldCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, color: Colors.white70, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color:
                  approved ? const Color(0xFF0E4F39) : const Color(0xFF423A1A),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: approved ? AppColors.primary : AppColors.warning,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
