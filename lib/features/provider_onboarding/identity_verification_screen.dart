import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/provider_repository.dart';

/// Route: AppRoutes.identityVerification ('/provider/identity') — matches Frame-12.png.
class IdentityVerificationScreen extends StatefulWidget {
  const IdentityVerificationScreen({super.key});

  @override
  State<IdentityVerificationScreen> createState() =>
      _IdentityVerificationScreenState();
}

class _IdentityVerificationScreenState
    extends State<IdentityVerificationScreen> {
  XFile? _frontFile;
  XFile? _backFile;
  XFile? _selfieFile;
  bool _submitting = false;

  bool get _frontUploaded => _frontFile != null;
  bool get _backUploaded => _backFile != null;
  bool get _selfieDone => _selfieFile != null;

  Future<void> _pickFront() async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file != null && mounted) setState(() => _frontFile = file);
  }

  Future<void> _pickBack() async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file != null && mounted) setState(() => _backFile = file);
  }

  Future<void> _openSelfie() async {
    final Object? res = await Navigator.of(context).pushNamed(
      AppRoutes.faceVerification,
    );
    if (res is XFile && mounted) {
      setState(() => _selfieFile = res);
    } else if (res == true && mounted) {
      final XFile? file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (file != null && mounted) setState(() => _selfieFile = file);
    }
  }

  Future<void> _submitDocuments() async {
    if (_submitting) return;
    if (_frontFile == null && _backFile == null && _selfieFile == null) {
      showMessage(
        context,
        AppL10n.pick(
          'Please upload at least one verification document.',
          'يرجى رفع مستند واحد على الأقل للتحقق.',
        ),
        isError: true,
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      if (_frontFile != null) {
        await ApiProviderRepository.instance.uploadDocument(
          docType: 'national_id_front',
          file: _frontFile,
        );
      }
      if (_backFile != null) {
        await ApiProviderRepository.instance.uploadDocument(
          docType: 'national_id_back',
          file: _backFile,
        );
      }
      if (_selfieFile != null) {
        await ApiProviderRepository.instance.uploadDocument(
          docType: 'selfie',
          file: _selfieFile,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.providerHome,
        (Route<dynamic> _) => false,
      );
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 16,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const San3aBackButton(),
                        const SizedBox(height: 8),
                        Text(
                          AppL10n.tr('Identity Verification'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppL10n.pick(
                            'For security, please upload your National\nID card to verify your account.',
                            'للأمان، يرجى رفع صورة بطاقة الرقم القومي\nللتحقق من حسابك.',
                          ),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          AppL10n.pick(
                            '1. Front of National ID',
                            '1. الوجه الأمامي للبطاقة',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _UploadBox(
                          uploaded: _frontUploaded,
                          highlight: true,
                          label: _frontUploaded
                              ? AppL10n.pick(
                                  'Front ID uploaded', 'تم رفع الوجه الأمامي')
                              : AppL10n.pick(
                                  'Tap to upload front side',
                                  'اضغط لرفع الوجه الأمامي',
                                ),
                          icon: Icons.arrow_upward_rounded,
                          onTap: _pickFront,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          AppL10n.pick(
                            '2. Back of National ID',
                            '2. الوجه الخلفي للبطاقة',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _UploadBox(
                          uploaded: _backUploaded,
                          highlight: false,
                          label: _backUploaded
                              ? AppL10n.pick(
                                  'Back ID uploaded', 'تم رفع الوجه الخلفي')
                              : AppL10n.pick(
                                  'Tap to upload back side',
                                  'اضغط لرفع الوجه الخلفي',
                                ),
                          icon: Icons.arrow_upward_rounded,
                          onTap: _pickBack,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          AppL10n.pick(
                              '3. Personal Selfie', '3. صورة سيلفي شخصية'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: _openSelfie,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 20,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.emeraldCard,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _selfieDone
                                    ? AppColors.primary
                                    : AppColors.emeraldBorder,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: _selfieDone
                                      ? AppColors.primary
                                      : AppColors.declineNavy,
                                  child: Icon(
                                    _selfieDone
                                        ? Icons.check_rounded
                                        : Icons.person_outline_rounded,
                                    color: _selfieDone
                                        ? const Color(0xFF052E20)
                                        : Colors.white70,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Text(
                                  _selfieDone
                                      ? AppL10n.pick(
                                          'Face verification completed',
                                          'تم التحقق من الوجه',
                                        )
                                      : AppL10n.pick(
                                          'Take a clear selfie',
                                          'التقط صورة سيلفي واضحة',
                                        ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(height: 20),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF05261B),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              AppL10n.pick(
                                'Your data is securely encrypted and never shared.',
                                'بياناتك مشفرة بأمان ولن تتم مشاركتها أبداً.',
                              ),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _submitting ? null : _submitDocuments,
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
                                    AppL10n.pick(
                                        'Submit Documents', 'إرسال المستندات'),
                                    style: const TextStyle(
                                      fontSize: 17,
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
              );
            },
          ),
        ),
      ),
    );
  }
}

class _UploadBox extends StatelessWidget {
  const _UploadBox({
    required this.uploaded,
    required this.highlight,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final bool uploaded;
  final bool highlight;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: AppColors.emeraldCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: (uploaded || highlight)
                ? AppColors.primary
                : AppColors.emeraldBorder,
            width: 1.5,
          ),
        ),
        child: Column(
          children: <Widget>[
            CircleAvatar(
              radius: 20,
              backgroundColor: (uploaded || highlight)
                  ? AppColors.primary.withValues(alpha: 0.2)
                  : AppColors.declineNavy,
              child: Icon(
                uploaded ? Icons.check_rounded : icon,
                color: (uploaded || highlight)
                    ? AppColors.primary
                    : Colors.white70,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                color: (uploaded || highlight)
                    ? AppColors.primary
                    : Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
