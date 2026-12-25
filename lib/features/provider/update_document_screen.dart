import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/provider_repository.dart';

/// Route: AppRoutes.updateDocument ('/provider/update-document') — matches Frame-31.png.
class UpdateDocumentScreen extends StatefulWidget {
  const UpdateDocumentScreen({super.key});

  @override
  State<UpdateDocumentScreen> createState() => _UpdateDocumentScreenState();
}

class _UpdateDocumentScreenState extends State<UpdateDocumentScreen> {
  int _selectedDoc = 0; // 0 = National ID, 1 = Selfie
  XFile? _pickedFile;
  bool _submitting = false;
  final TextEditingController _reason = TextEditingController();

  bool get _uploaded => _pickedFile != null;

  Future<void> _pickFile() async {
    final XFile? file = await ImagePicker().pickImage(
      source: _selectedDoc == 1 ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 85,
    );
    if (file != null && mounted) {
      setState(() => _pickedFile = file);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (_pickedFile == null) {
      showMessage(
        context,
        AppL10n.pick('Please upload a document photo first.',
            'يرجى رفع صورة المستند أولاً.'),
        isError: true,
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await ApiProviderRepository.instance.uploadDocument(
        docType: _selectedDoc == 1 ? 'selfie' : 'national_id_front',
        file: _pickedFile,
        isUpdate: true,
      );
      if (!mounted) return;
      showMessage(
        context,
        AppL10n.pick(
          'Document update submitted for review',
          'تم إرسال طلب تحديث المستند للمراجعة',
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                        AppL10n.tr('Update Document'),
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
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A3D2C),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.warning),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        AppL10n.pick(
                          'Re-verification Required',
                          'مطلوب إعادة التحقق',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppL10n.pick(
                          'Updating documents will temporarily pause new job requests.',
                          'سيؤدي تحديث المستندات إلى إيقاف استقبال الطلبات مؤقتاً.',
                        ),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  AppL10n.pick(
                    'Select Document to Update',
                    'اختر المستند المراد تحديثه',
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _DocOption(
                  icon: Icons.badge_rounded,
                  label: AppL10n.pick(
                    'National ID (Front & Back)',
                    'بطاقة الرقم القومي (الأمام والخلف)',
                  ),
                  selected: _selectedDoc == 0,
                  onTap: () => setState(() => _selectedDoc = 0),
                ),
                const SizedBox(height: 10),
                _DocOption(
                  icon: Icons.camera_alt_rounded,
                  label: AppL10n.pick(
                    'Face Verification Selfie',
                    'صورة سيلفي للتحقق من الوجه',
                  ),
                  selected: _selectedDoc == 1,
                  onTap: () => setState(() => _selectedDoc = 1),
                ),
                const SizedBox(height: 20),
                Text(
                  AppL10n.pick('Upload New Photos', 'رفع صور جديدة'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _pickFile,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primary, width: 1.5),
                    ),
                    child: Column(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: const Color(0xFF0D4E38),
                          child: Icon(
                            _uploaded
                                ? Icons.check_rounded
                                : Icons.upload_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _uploaded
                              ? AppL10n.pick(
                                  'New document photo uploaded',
                                  'تم رفع صورة المستند الجديد',
                                )
                              : AppL10n.pick(
                                  'Tap to upload clear photo',
                                  'اضغط لرفع صورة واضحة',
                                ),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppL10n.pick(
                            'Supports: JPG, PNG (Max 10MB)',
                            'يدعم: JPG, PNG (بحد أقصى 10 ميجابايت)',
                          ),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  AppL10n.pick(
                    'Reason for Update (Optional)',
                    'سبب التحديث (اختياري)',
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _reason,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: AppL10n.pick(
                      'e.g., Renewed ID / Changed appearance...',
                      'مثال: تجديد البطاقة / تغيير المظهر...',
                    ),
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 13.5,
                    ),
                    filled: true,
                    fillColor: AppColors.emeraldCard,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: const Color(0xFF052E20),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Color(0xFF052E20),
                            ),
                          )
                        : Text(
                            AppL10n.tr('Submit for Review'),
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

class _DocOption extends StatelessWidget {
  const _DocOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.emeraldCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, color: Colors.white70, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (selected)
              const CircleAvatar(
                radius: 12,
                backgroundColor: AppColors.primary,
                child: Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: Color(0xFF052E20),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
