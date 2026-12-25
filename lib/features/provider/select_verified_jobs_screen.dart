import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/network/api_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/provider_repository.dart';

/// Route: AppRoutes.selectVerifiedJobs ('/provider/verified-jobs') — matches Frame-36.png.
class SelectVerifiedJobsScreen extends StatefulWidget {
  const SelectVerifiedJobsScreen({super.key});

  @override
  State<SelectVerifiedJobsScreen> createState() =>
      _SelectVerifiedJobsScreenState();
}

class _SelectVerifiedJobsScreenState extends State<SelectVerifiedJobsScreen> {
  final Set<int> _selected = <int>{};
  List<Map<String, dynamic>> _jobs = <Map<String, dynamic>>[];
  List<String> _uploadedKeys = <String>[];
  bool _loading = true;
  bool _uploadingPhoto = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final List<dynamic> results =
          await Future.wait<dynamic>(<Future<dynamic>>[
        ApiProviderRepository.instance.getVerifiedJobs(),
        ApiProviderRepository.instance.getPortfolio(),
      ]);
      if (!mounted) return;
      setState(() {
        _jobs = results[0] as List<Map<String, dynamic>>;
        _uploadedKeys = results[1] as List<String>;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickAndUploadWorkPhoto() async {
    if (_uploadingPhoto) return;
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;
    setState(() => _uploadingPhoto = true);
    try {
      final String key =
          await ApiProviderRepository.instance.uploadPortfolioPhoto(file);
      if (key.isNotEmpty) {
        final List<String> next = <String>[..._uploadedKeys, key];
        await ApiProviderRepository.instance.savePortfolio(next);
        if (!mounted) return;
        setState(() => _uploadedKeys = next);
        showMessage(
          context,
          AppL10n.pick(
            'Work photo added to your portfolio!',
            'تمت إضافة صورة العمل إلى معرض أعمالك!',
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _removePortfolioKey(String key) async {
    final List<String> next =
        _uploadedKeys.where((String k) => k != key).toList();
    setState(() => _uploadedKeys = next);
    try {
      await ApiProviderRepository.instance.savePortfolio(next);
    } catch (_) {}
  }

  Future<void> _savePortfolio() async {
    if (_saving) return;
    final List<String> keys = <String>{
      ..._uploadedKeys,
      for (final int idx in _selected)
        if (_jobs[idx]['proof_key'] is String &&
            (_jobs[idx]['proof_key'] as String).isNotEmpty)
          _jobs[idx]['proof_key'] as String,
    }.toList();
    if (keys.isEmpty) {
      showMessage(
        context,
        AppL10n.pick(
          'Upload a work photo or select a verified job first.',
          'ارفع صورة من أعمالك أو اختر عملاً موثقاً أولاً.',
        ),
        isError: true,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiProviderRepository.instance.savePortfolio(keys);
      if (!mounted) return;
      showMessage(
        context,
        AppL10n.pick(
          '${keys.length} portfolio photo(s) saved to your profile',
          'تم حفظ ${keys.length} صورة في معرض أعمالك',
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.pick(
                          'Select from Verified Jobs',
                          'اختر من الأعمال الموثقة',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: _uploadingPhoto ? null : _pickAndUploadWorkPhoto,
                    icon: _uploadingPhoto
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        : const Icon(
                            Icons.add_photo_alternate_rounded,
                            color: AppColors.primary,
                          ),
                    label: Text(
                      AppL10n.pick(
                        'Upload Photo of Recent Work',
                        'رفع صورة من آخر أعمالك',
                      ),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                if (_uploadedKeys.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 82,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _uploadedKeys.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (BuildContext context, int i) {
                        final String key = _uploadedKeys[i];
                        final String url =
                            ApiConfig.resolveMediaUrl('/api/v1/files/$key');
                        return Stack(
                          children: <Widget>[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                url,
                                width: 82,
                                height: 82,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 82,
                                  height: 82,
                                  color: AppColors.emeraldCard,
                                  child: const Icon(
                                    Icons.broken_image_rounded,
                                    color: Colors.white54,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => _removePortfolioKey(key),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.emeraldBorder),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.verified_user_rounded,
                        color: Color(0xFFEF4444),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              AppL10n.pick(
                                'Verified App Work Only',
                                'أعمال موثقة عبر التطبيق فقط',
                              ),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              AppL10n.pick(
                                'Select photos from your completed HIRAFY jobs to display.',
                                'اختر صوراً من أعمالك المكتملة لعرضها.',
                              ),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                      : _jobs.isEmpty
                          ? Center(
                              child: Text(
                                AppL10n.pick(
                                  'No completed verified jobs yet.',
                                  'لا توجد أعمال موثقة مكتملة بعد.',
                                ),
                                style: const TextStyle(color: Colors.white70),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _jobs.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (BuildContext context, int i) {
                                final Map<String, dynamic> j = _jobs[i];
                                final bool active = _selected.contains(i);
                                final String title =
                                    '${j['se_name'] ?? 'Job'} #${j['bo_id'] ?? ''}';
                                final String client =
                                    '${j['u_f_name'] ?? ''} ${j['u_l_name'] ?? ''}'
                                        .replaceAll(' -', '')
                                        .trim();
                                return GestureDetector(
                                  onTap: () => setState(() {
                                    if (active) {
                                      _selected.remove(i);
                                    } else {
                                      _selected.add(i);
                                    }
                                  }),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppColors.emeraldCard,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: active
                                            ? AppColors.primary
                                            : Colors.transparent,
                                        width: 1.8,
                                      ),
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Container(
                                          width: 62,
                                          height: 62,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF06251B),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Icon(
                                            Icons.verified_rounded,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Text(
                                                title,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Client: ${client.isNotEmpty ? client : 'Customer'}',
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.7),
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: active
                                                ? AppColors.primary
                                                : Colors.transparent,
                                            border: Border.all(
                                              color: active
                                                  ? AppColors.primary
                                                  : Colors.white38,
                                              width: 2,
                                            ),
                                          ),
                                          child: active
                                              ? const Icon(
                                                  Icons.check_rounded,
                                                  size: 16,
                                                  color: Color(0xFF052E20),
                                                )
                                              : null,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                ),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _savePortfolio,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: const Color(0xFF052E20),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Color(0xFF052E20),
                            ),
                          )
                        : Text(
                            AppL10n.pick(
                              'Add Selected to Profile',
                              'إضافة المحدد للملف الشخصي',
                            ),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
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
