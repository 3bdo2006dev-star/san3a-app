import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../state/account_controller.dart';

/// Route: AppRoutes.settings ('/settings')
/// "App Language" / "لغة البرنامج" matching Frame-37.png & Frame-38.png.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late String _langCode = AccountController.instance.locale.languageCode;

  void _save() {
    AccountController.instance.setLocale(Locale(_langCode));
    showMessage(
      context,
      _langCode == 'ar' ? 'تم حفظ اللغة العربية' : 'Language set to English',
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bool isAr = _langCode == 'ar';

    return Scaffold(
      body: San3aBackground(
        showGrid: false,
        showAccentLines: false,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            child: Column(
              crossAxisAlignment:
                  isAr ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        isAr ? 'لغة البرنامج' : 'App Language',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
                const SizedBox(height: 32),
                Text(
                  isAr ? 'أختر لغتك' : 'Choose Preferred Language',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isAr
                      ? 'أختر اللغة التي تريدها علي البرنامج'
                      : 'Select your primary language for the app interface.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 24),
                _LanguageTile(
                  badgeText: 'ع',
                  badgeColor: AppColors.primary,
                  title: 'العربية',
                  subtitle: isAr ? 'Arabic (موصى به)' : 'Arabic',
                  selected: isAr,
                  onTap: () => setState(() => _langCode = 'ar'),
                ),
                const SizedBox(height: 16),
                _LanguageTile(
                  badgeText: 'EN',
                  badgeColor: const Color(0xFF1D4ED8),
                  title: 'English',
                  subtitle: isAr
                      ? 'English (US)'
                      : 'English (US) • Recommended',
                  selected: !isAr,
                  onTap: () => setState(() => _langCode = 'en'),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: OutlinedButton(
                    onPressed: _save,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      isAr ? 'حفظ التغييرات' : 'Save Changes',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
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

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.badgeText,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String badgeText;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.emeraldCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.8,
          ),
        ),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              radius: 18,
              backgroundColor: badgeColor.withValues(alpha: 0.22),
              child: Text(
                badgeText,
                style: TextStyle(
                  color: badgeColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: selected
                          ? AppColors.primary
                          : Colors.white.withValues(alpha: 0.65),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color: selected
                      ? AppColors.primary
                      : Colors.white.withValues(alpha: 0.35),
                  width: 2,
                ),
              ),
              child: selected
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
  }
}
