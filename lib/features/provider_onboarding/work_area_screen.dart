import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/location/egypt_governorates.dart';
import '../../core/location/picked_location.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/provider_repository.dart';
import '../../state/account_controller.dart';

/// Route: AppRoutes.workArea ('/provider/work-area') — Governorate & Coverage Radius.
class WorkAreaScreen extends StatefulWidget {
  const WorkAreaScreen({
    super.key,
    this.isFromProfile = false,
  });

  final bool isFromProfile;

  @override
  State<WorkAreaScreen> createState() => _WorkAreaScreenState();
}

class _WorkAreaScreenState extends State<WorkAreaScreen> {
  double _radiusKm = 10;
  bool _saving = false;
  late EgyptGovernorate _selectedGovernorate;
  final TextEditingController _areaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final PickedLocation? saved = AccountController.instance.currentLocation;
    if (saved != null) {
      _selectedGovernorate = EgyptGovernorates.findByName(saved.city);
      if (saved.area.isNotEmpty && saved.area != saved.city) {
        _areaCtrl.text = saved.area;
      }
      if (saved.radiusKm != null) {
        _radiusKm = saved.radiusKm!.toDouble().clamp(3, 25);
      }
    } else {
      _selectedGovernorate = EgyptGovernorates.findByName('Beheira');
    }
  }

  @override
  void dispose() {
    _areaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickGovernorate() async {
    final EgyptGovernorate? picked = await EgyptGovernorates.showPicker(
      context,
      selectedName: _selectedGovernorate.nameEn,
    );
    if (picked != null && mounted) {
      setState(() => _selectedGovernorate = picked);
    }
  }

  Future<void> _confirmArea() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final int radius = _radiusKm.round();
      final String areaName = _areaCtrl.text.trim().isNotEmpty
          ? _areaCtrl.text.trim()
          : _selectedGovernorate.nameEn;

      await ApiProviderRepository.instance.saveWorkArea(
        city: _selectedGovernorate.nameEn,
        area: areaName,
        lat: _selectedGovernorate.lat,
        lng: _selectedGovernorate.lng,
        radiusKm: radius.toDouble(),
      );

      final PickedLocation updated = _selectedGovernorate.toPickedLocation(
        areaDetail: _areaCtrl.text.trim(),
        radiusKm: radius,
      );
      AccountController.instance.setCurrentLocation(updated);

      if (!mounted) return;
      if (widget.isFromProfile) {
        Navigator.of(context).pop(updated);
      } else {
        Navigator.of(context).pushNamed(AppRoutes.identityVerification);
      }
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.tr('Work Area'),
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
                const SizedBox(height: 24),
                Text(
                  AppL10n.pick(
                    'Select Your Governorate',
                    'اختر محافظتك',
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppL10n.pick(
                    'Choose the Egyptian governorate where you provide services.',
                    'اختر المحافظة التي تقدم فيها خدماتك.',
                  ),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickGovernorate,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF062C1F),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.location_city_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                AppL10n.pick('Governorate', 'المحافظة'),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedGovernorate.localizedName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.primary,
                          size: 28,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppL10n.pick(
                    'District / Area (optional)',
                    'المركز / المنطقة (اختياري)',
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _areaCtrl,
                  style: const TextStyle(color: Color(0xFF0F2A23)),
                  decoration: InputDecoration(
                    hintText: AppL10n.pick(
                      'e.g. Maadi, El-Mahmoudeya, Smouha...',
                      'مثال: المعادي، المحمودية، سموحة...',
                    ),
                    hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF062C1F),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.emeraldBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text.rich(
                        TextSpan(
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                          children: <InlineSpan>[
                            TextSpan(
                              text: AppL10n.pick(
                                'Coverage Radius: ',
                                'نطاق التغطية: ',
                              ),
                            ),
                            TextSpan(
                              text: AppL10n.pick(
                                '${_radiusKm.round()} km',
                                '${_radiusKm.round()} كم',
                              ),
                              style: const TextStyle(color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                      Slider(
                        value: _radiusKm,
                        min: 3,
                        max: 25,
                        activeColor: AppColors.primary,
                        inactiveColor: const Color(0xFF163A2E),
                        thumbColor: Colors.white,
                        onChanged: (double v) => setState(() => _radiusKm = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _confirmArea,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: const Color(0xFF052E20),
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
                              color: Color(0xFF052E20),
                            ),
                          )
                        : Text(
                            AppL10n.pick('Confirm Area', 'تأكيد النطاق'),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
