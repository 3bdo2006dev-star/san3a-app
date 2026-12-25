import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/network/api_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/account_models.dart';
import '../../data/repositories/account_repository.dart';
import '../../state/account_controller.dart';

/// Route: AppRoutes.editProfile ('/profile/edit')
/// "Personal Information" matching Frame.png.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  bool _saving = false;
  Uint8List? _avatarBytes;

  @override
  void initState() {
    super.initState();
    final UserProfile p = AccountController.instance.profile;
    _name = TextEditingController(
      text: p.fullName.isNotEmpty ? p.fullName : 'Youssef',
    );
    _phone = TextEditingController(
      text: p.phone.isNotEmpty ? p.phone : '+20 1064634660',
    );
    _email = TextEditingController(text: p.email);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;
    final Uint8List bytes = await file.readAsBytes();
    setState(() {
      _saving = true;
      _avatarBytes = bytes;
    });
    try {
      final String url =
          await ApiAccountRepository.instance.uploadAvatar(file);
      final UserProfile current = AccountController.instance.profile;
      AccountController.instance.updateProfile(
        current.copyWith(profileImage: url),
      );
      if (!mounted) return;
      showMessage(
        context,
        AppL10n.pick('Profile photo updated', 'تم تحديث الصورة الشخصية'),
      );
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await AccountController.instance.updateProfileRemote(
        fullName: _name.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
      );
      if (!mounted) return;
      showMessage(
        context,
        AppL10n.pick('Changes saved successfully', 'تم حفظ التغييرات بنجاح'),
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
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.tr('Personal Information'),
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
                const SizedBox(height: 26),
                Center(
                  child: Stack(
                    children: <Widget>[
                      Builder(
                        builder: (BuildContext context) {
                          final String imgUrl = ApiConfig.resolveMediaUrl(
                            AccountController.instance.profile.profileImage,
                          );
                          ImageProvider? bgImage;
                          if (_avatarBytes != null) {
                            bgImage = MemoryImage(_avatarBytes!);
                          } else if (imgUrl.isNotEmpty) {
                            bgImage = NetworkImage(imgUrl);
                          }
                          return CircleAvatar(
                            radius: 44,
                            backgroundColor: AppColors.primary,
                            backgroundImage: bgImage,
                            child: bgImage == null
                                ? Text(
                                    _name.text.isNotEmpty
                                        ? _name.text[0].toUpperCase()
                                        : 'Y',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  )
                                : null,
                          );
                        },
                      ),
                      PositionedDirectional(
                        end: 0,
                        bottom: 0,
                        child: GestureDetector(
                          onTap: _saving ? null : _pickAvatar,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.edit_rounded,
                              color: Color(0xFF052E20),
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                _InfoLabel(AppL10n.tr('Full Name')),
                const SizedBox(height: 8),
                _InfoField(
                  controller: _name,
                  hint: AppL10n.tr('Enter your full name'),
                ),
                const SizedBox(height: 18),
                _InfoLabel(AppL10n.tr('Phone Number')),
                const SizedBox(height: 8),
                _InfoField(
                  controller: _phone,
                  hint: '+20 1064634660',
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 18),
                _InfoLabel(AppL10n.pick('Email Address', 'البريد الإلكتروني')),
                const SizedBox(height: 8),
                _InfoField(
                  controller: _email,
                  hint: AppL10n.tr('Enter your email'),
                  keyboardType: TextInputType.emailAddress,
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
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
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            AppL10n.tr('Save Changes'),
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

class _InfoLabel extends StatelessWidget {
  const _InfoLabel(this.text);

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

class _InfoField extends StatelessWidget {
  const _InfoField({
    required this.controller,
    required this.hint,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(
        color: Color(0xFF0F2A23),
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
