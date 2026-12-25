import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/support_repository.dart';

/// Route: AppRoutes.emailUs ('/support/email') — matches Frame-7.png.
class EmailUsScreen extends StatefulWidget {
  const EmailUsScreen({super.key});

  @override
  State<EmailUsScreen> createState() => _EmailUsScreenState();
}

class _EmailUsScreenState extends State<EmailUsScreen> {
  final TextEditingController _subject = TextEditingController();
  final TextEditingController _message = TextEditingController();
  String? _attachmentPath;
  bool _submitting = false;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file != null && mounted) {
      setState(() => _attachmentPath = file.path);
    }
  }

  Future<void> _submit() async {
    if (_subject.text.trim().isEmpty || _message.text.trim().length < 5) {
      showMessage(
        context,
        AppL10n.pick(
          'Please fill in subject and a detailed message (at least 5 characters).',
          'يرجى إدخال الموضوع ورسالة تفصيلية (5 أحرف على الأقل).',
        ),
        isError: true,
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      String? attachmentUrl;
      if (_attachmentPath != null) {
        attachmentUrl = await ApiSupportRepository.instance
            .uploadAttachment(_attachmentPath!, folder: 'complaints');
      }
      await ApiSupportRepository.instance.createTicket(
        category: 'general_inquiry',
        subject: _subject.text.trim(),
        description: _message.text.trim(),
        attachmentUrl: attachmentUrl,
      );
      if (!mounted) return;
      showMessage(
        context,
        AppL10n.pick(
          'Ticket submitted! We will reply within 24 hours.',
          'تم إرسال الرسالة! سنرد عليك خلال 24 ساعة.',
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
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.tr('Email Us'),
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
                const SizedBox(height: 20),
                Text(
                  AppL10n.pick('Send us a message', 'أرسل لنا رسالة'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppL10n.pick(
                    "We'll get back to you within 24 hours.",
                    'سنرد عليك خلال 24 ساعة.',
                  ),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  AppL10n.tr('Subject'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _subject,
                  style: const TextStyle(color: Color(0xFF0F2A23)),
                  decoration: InputDecoration(
                    hintText: AppL10n.pick(
                      'e.g., Problem with my recent booking',
                      'مثال: مشكلة في طلبي الأخير',
                    ),
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor: Colors.white,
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
                const SizedBox(height: 18),
                Text(
                  AppL10n.pick('Your Message', 'رسالتك'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _message,
                  maxLines: 5,
                  style: const TextStyle(color: Color(0xFF0F2A23)),
                  decoration: InputDecoration(
                    hintText: AppL10n.pick(
                      'Describe your issue in detail...',
                      'اشرح مشكلتك بالتفصيل...',
                    ),
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.all(16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  AppL10n.pick('Attachments (Optional)', 'المرفقات (اختياري)'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _pickAttachment,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          _attachmentPath != null
                              ? Icons.check_circle_rounded
                              : Icons.attach_file_rounded,
                          color: _attachmentPath != null
                              ? AppColors.primary
                              : const Color(0xFF64748B),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _attachmentPath != null
                              ? _attachmentPath!.split(RegExp(r'[/\\]')).last
                              : AppL10n.pick(
                                  'Upload a screenshot or file',
                                  'ارفع لقطة شاشة أو ملف',
                                ),
                          style: TextStyle(
                            color: _attachmentPath != null
                                ? AppColors.primaryDark
                                : const Color(0xFF64748B),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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
                      foregroundColor: Colors.white,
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
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            AppL10n.pick('Send Message', 'إرسال الرسالة'),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
