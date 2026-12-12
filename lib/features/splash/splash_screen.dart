import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/auth_repository.dart';
import '../../state/account_controller.dart';
import '../../state/bookings_controller.dart';
import '../../state/chat_controller.dart';

/// Route: AppRoutes.splash ('/') — matches Frame 28 -> Frame 1.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(parent: _anim, curve: Curves.easeOutBack),
    );

    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await AccountController.instance.initLocale();
    final Future<AppUser?> sessionFuture =
        ApiAuthRepository.instance.restoreSession();
    await Future.wait<void>(<Future<void>>[
      Future<void>.delayed(const Duration(milliseconds: 1600)),
      sessionFuture.then((_) {}),
    ]);

    final AppUser? user = await sessionFuture;
    if (!mounted) return;

    if (user != null) {
      AccountController.instance.syncFromUser(user);
      unawaited(AccountController.instance.loadFromBackend());
      if (user.role == UserRole.customer) {
        unawaited(BookingsController.instance.load());
      }
      unawaited(ChatController.instance.loadThreads());
      Navigator.of(context).pushReplacementNamed(
        user.role == UserRole.admin
            ? AppRoutes.adminDashboard
            : (user.role == UserRole.provider
                ? AppRoutes.providerHome
                : AppRoutes.home),
      );
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.appLanguage);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: const San3aLogoCircle(size: 240),
            ),
          ),
        ),
      ),
    );
  }
}
