import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../constants/app_constants.dart';

/// Unified text form field using InputDecorationTheme from AppTheme.
/// Supports both `isPassword` (Auth module) and `obscureText` / named constructors.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.helperText,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.onFieldSubmitted,
    this.onTap,
    this.inputFormatters,
    this.obscureText = false,
    this.isPassword = false,
    this.enabled = true,
    this.readOnly = false,
    this.maxLines = 1,
    this.maxLength,
    this.autofocus = false,
  });

  const AppTextField.password({
    super.key,
    this.controller,
    this.label = 'Password',
    this.hint,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.onFieldSubmitted,
    this.textInputAction = TextInputAction.done,
  })  : helperText = null,
        prefixIcon = Icons.lock_outline,
        suffixIcon = null,
        keyboardType = TextInputType.visiblePassword,
        onTap = null,
        inputFormatters = null,
        obscureText = true,
        isPassword = true,
        enabled = true,
        readOnly = false,
        maxLines = 1,
        maxLength = null,
        autofocus = false;

  const AppTextField.search({
    super.key,
    this.controller,
    this.hint = 'Search...',
    this.onChanged,
    this.onSubmitted,
    this.onFieldSubmitted,
    this.suffixIcon,
    this.autofocus = false,
  })  : label = null,
        helperText = null,
        prefixIcon = Icons.search,
        keyboardType = TextInputType.text,
        textInputAction = TextInputAction.search,
        validator = null,
        onTap = null,
        inputFormatters = null,
        obscureText = false,
        isPassword = false,
        enabled = true,
        readOnly = false,
        maxLines = 1,
        maxLength = null;

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? helperText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onFieldSubmitted;
  final VoidCallback? onTap;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final bool isPassword;
  final bool enabled;
  final bool readOnly;
  final int maxLines;
  final int? maxLength;
  final bool autofocus;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscure = widget.obscureText || widget.isPassword;

  bool get _hasPasswordToggle => widget.obscureText || widget.isPassword;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    Widget? suffix = widget.suffixIcon;
    if (_hasPasswordToggle) {
      suffix = IconButton(
        icon: Icon(
          _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: AppSizes.iconMd,
        ),
        onPressed: () => setState(() => _obscure = !_obscure),
      );
    }

    return TextFormField(
      controller: widget.controller,
      obscureText: _hasPasswordToggle && _obscure,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted ?? widget.onSubmitted,
      onTap: widget.onTap,
      inputFormatters: widget.inputFormatters,
      maxLines: _hasPasswordToggle ? 1 : widget.maxLines,
      maxLength: widget.maxLength,
      style: Theme.of(context).textTheme.bodyLarge,
      cursorColor: scheme.primary,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        helperText: widget.helperText,
        counterText: '',
        prefixIcon: widget.prefixIcon == null
            ? null
            : Icon(widget.prefixIcon, size: AppSizes.iconMd),
        suffixIcon: suffix,
      ),
    );
  }
}
