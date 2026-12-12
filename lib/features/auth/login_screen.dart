import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/auth_repository.dart';
import '../../state/account_controller.dart';
import '../../state/bookings_controller.dart';
import '../../state/chat_controller.dart';

/// Route: AppRoutes.login ('/login') — matches Frame 6.png.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.repository,
    this.role = UserRole.customer,
  });

  final AuthRepository? repository;
  final UserRole role;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _identifier = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _obscure = true;
  bool _isLoading = false;

  AuthRepository get _repo => widget.repository ?? ApiAuthRepository.instance;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);
    try {
      final AppUser user = await _repo
          .login(
            identifier: _identifier.text,
            password: _password.text,
          )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      AccountController.instance.syncFromUser(user);
      unawaited(AccountController.instance.loadFromBackend().catchError((_) {}));
      if (user.role == UserRole.customer) {
        unawaited(BookingsController.instance.load().catchError((_) {}));
      }
      unawaited(ChatController.instance.loadThreads().catchError((_) {}));
      final String targetRoute = user.role == UserRole.admin
          ? AppRoutes.adminDashboard
          : (user.role == UserRole.provider
              ? AppRoutes.providerHome
              : AppRoutes.home);
      Navigator.of(context).pushNamedAndRemoveUntil(
        targetRoute,
        (Route<dynamic> _) => false,
      );
    } on TimeoutException {
      if (!mounted) return;
      showMessage(
        context,
        AppL10n.pick(
          'Connection timed out. Make sure the backend server is running.',
          'انتهت مهلة الاتصال. تأكد من تشغيل السيرفر.',
        ),
        isError: true,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message, isError: true);
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const San3aBackButton(),
                  const SizedBox(height: 12),
                  Text(
                    AppL10n.pick('Login', 'تسجيل الدخول'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(color: Colors.white, fontSize: 15.5),
                      children: <InlineSpan>[
                        TextSpan(
                          text: AppL10n.pick('Welcome back to ', 'أهلا بكم مجدداً في '),
                        ),
                        const TextSpan(
                          text: 'SAN3A',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),
                  _FieldLabel(AppL10n.tr('Phone Number or Email')),
                  const SizedBox(height: 8),
                  _WhiteInputField(
                    controller: _identifier,
                    hint: AppL10n.pick(
                      'Enter your phone number or Email',
                      'أدخل رقم هاتفك أو بريدك الإلكتروني',
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: Validators.emailOrPhone,
                  ),
                  const SizedBox(height: 20),
                  _FieldLabel(AppL10n.tr('Password')),
                  const SizedBox(height: 8),
                  _WhiteInputField(
                    controller: _password,
                    hint: AppL10n.tr('Enter your password'),
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    validator: Validators.password,
                    onFieldSubmitted: (_) => _submit(),
                    suffix: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pushNamed(
                        AppRoutes.forgotPassword,
                      ),
                      child: Text(
                        AppL10n.tr('Forgot Password?'),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                          color: AppColors.primary,
                          width: 2,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.primary,
                              ),
                            )
                          : Text(
                              AppL10n.pick('Login', 'تسجيل الدخول'),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Center(
                    child: Column(
                      children: <Widget>[
                        Text(
                          AppL10n.tr("Don't have an account?"),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.register,
                            arguments: widget.role,
                          ),
                          child: Text(
                            AppL10n.pick('Create new account', 'إنشاء حساب جديد'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Wrap(
                      spacing: 8,
                      children: <Widget>[
                        ActionChip(
                          label: Text(AppL10n.pick('Demo Customer', 'تجربة عميل')),
                          onPressed: () {
                            _identifier.text = 'customer@san3a.app';
                            _password.text = 'Customer123';
                          },
                        ),
                        ActionChip(
                          label: Text(AppL10n.pick('Demo Craftsman', 'تجربة حرفي')),
                          onPressed: () {
                            _identifier.text = 'provider@san3a.app';
                            _password.text = 'Provider123';
                          },
                        ),
                        ActionChip(
                          label: Text(AppL10n.pick('Demo Admin', 'تجربة إدارة')),
                          onPressed: () {
                            _identifier.text = 'admin@san3a.app';
                            _password.text = 'admin123';
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _WhiteInputField extends StatelessWidget {
  const _WhiteInputField({
    required this.controller,
    required this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onFieldSubmitted,
    this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      onFieldSubmitted: onFieldSubmitted,
      style: const TextStyle(
        color: Color(0xFF0F2A23),
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Color(0xFF9CA3AF),
          fontSize: 14.5,
        ),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: suffix,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorStyle: const TextStyle(color: Color(0xFFFCA5A5)),
      ),
    );
  }
}
