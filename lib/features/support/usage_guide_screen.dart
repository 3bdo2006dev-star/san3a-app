import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';

/// Route: AppRoutes.usageGuide ('/support/guide') — matches Frame-5.png.
class UsageGuideScreen extends StatelessWidget {
  const UsageGuideScreen({super.key});

  static const List<MapEntry<String, String>> _steps =
      <MapEntry<String, String>>[
    MapEntry<String, String>(
      'Find a Professional',
      'Browse categories or use search to find top-rated craftsmen near you.',
    ),
    MapEntry<String, String>(
      'Book & Confirm',
      'Check reviews, pick a suitable time, and confirm your exact location.',
    ),
    MapEntry<String, String>(
      'Easy Communication',
      'Use the in-app chat or call features to communicate securely with the worker.',
    ),
    MapEntry<String, String>(
      'Pay & Rate',
      "Pay securely via app or cash. Don't forget to rate your experience to help others!",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 16, 8),
                child: Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.tr('Help & Support'),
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
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: <Widget>[
                    Text(
                      AppL10n.pick('App Usage Guide', 'دليل استخدام التطبيق'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppL10n.pick(
                        'Follow these simple steps to get the best experience out of San3a.',
                        'اتبع هذه الخطوات البسيطة للحصول على أفضل تجربة مع SAN3A.',
                      ),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 22),
                    ...List<Widget>.generate(_steps.length, (int i) {
                      final MapEntry<String, String> s = _steps[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: AppColors.creamCircle,
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 16,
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
                                      AppL10n.tr(s.key),
                                      style: const TextStyle(
                                        color: Color(0xFF0F2A23),
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      AppL10n.tr(s.value),
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 13.5,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => Navigator.of(context)
                          .pushNamed(AppRoutes.helpSupport),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF2F0),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: <Widget>[
                            const CircleAvatar(
                              radius: 17,
                              backgroundColor: Color(0xFF94A3B8),
                              child: Icon(
                                Icons.question_mark_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    AppL10n.pick(
                                      'Still need help?',
                                      'هل ما زلت بحاجة للمساعدة؟',
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xFF0F2A23),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    AppL10n.pick(
                                      'Contact our support team',
                                      'تواصل مع فريق الدعم',
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              AppL10n.isAr
                                  ? Icons.chevron_left_rounded
                                  : Icons.chevron_right_rounded,
                              color: const Color(0xFF0F2A23),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
