import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';

/// Route: AppRoutes.faceVerification ('/provider/face-verification') — matches Frame-32.png.
class FaceVerificationScreen extends StatelessWidget {
  const FaceVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.forest,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 16, 10),
              child: Row(
                children: <Widget>[
                  const San3aBackButton(),
                  Expanded(
                    child: Text(
                      AppL10n.tr('Face Verification'),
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
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.emeraldCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.emeraldBorder),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.lightbulb_rounded,
                      color: AppColors.creamCircle,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            AppL10n.pick(
                              'Position your face in the frame',
                              'ضع وجهك داخل الإطار',
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppL10n.pick(
                              'Ensure good lighting and remove sunglasses.',
                              'تأكد من الإضاءة الجيدة وأزل النظارات الشمسية.',
                            ),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            Container(
              width: 224,
              height: 292,
              decoration: BoxDecoration(
                color: const Color(0xFF0A4330),
                borderRadius: BorderRadius.circular(140),
                border: Border.all(color: AppColors.primary, width: 3),
              ),
              child: const Icon(
                Icons.person_rounded,
                size: 150,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 26),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF073123),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const CircleAvatar(
                      radius: 5, backgroundColor: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    AppL10n.pick(
                      'Face Detected (98%)',
                      'تم التعرف على الوجه (98%)',
                    ),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              color: const Color(0xFF052419),
              child: Center(
                child: GestureDetector(
                  onTap: () async {
                    final XFile? file = await ImagePicker().pickImage(
                      source: ImageSource.camera,
                      preferredCameraDevice: CameraDevice.front,
                      imageQuality: 85,
                    );
                    if (!context.mounted) return;
                    if (file != null) {
                      Navigator.of(context).pop(file);
                    } else {
                      Navigator.of(context).pop(true);
                    }
                  },
                  child: Container(
                    width: 68,
                    height: 68,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const CircleAvatar(
                      backgroundColor: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
