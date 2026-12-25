import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/location/egypt_governorates.dart';
import '../../core/location/picked_location.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';

/// Route: AppRoutes.myLocation ('/location') — matches Frame-3.png.
class MyLocationScreen extends StatefulWidget {
  const MyLocationScreen({
    super.key,
    this.initialLocation = 'Beheira',
  });

  final String initialLocation;

  @override
  State<MyLocationScreen> createState() => _MyLocationScreenState();
}

class _MyLocationScreenState extends State<MyLocationScreen> {
  late String _location = widget.initialLocation;
  PickedLocation? _pickedLocation;

  Future<void> _changeLocation() async {
    final Object? picked = await Navigator.of(context).pushNamed(
      AppRoutes.selectLocation,
      arguments: _location,
    );
    if (!mounted) return;
    if (picked is PickedLocation) {
      setState(() {
        _pickedLocation = picked;
        _location = picked.formattedAddress;
      });
    } else if (picked is String && picked.trim().isNotEmpty) {
      setState(() {
        _pickedLocation = null;
        _location = picked.trim();
      });
    }
  }

  Future<void> _quickPickGovernorate() async {
    final EgyptGovernorate? gov = await EgyptGovernorates.showPicker(
      context,
      selectedName: _location,
    );
    if (gov == null || !mounted) return;
    final PickedLocation loc = gov.toPickedLocation();
    setState(() {
      _pickedLocation = loc;
      _location = loc.formattedAddress;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.tr('My Location'),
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
                const SizedBox(height: 36),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 22,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.creamCircle,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              AppL10n.pick(
                                'Current Governorate',
                                'المحافظة الحالية',
                              ),
                              style: const TextStyle(
                                color: Color(0xFF0F2A23),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _location,
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _changeLocation,
                        child: Text(
                          AppL10n.tr('Change'),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _quickPickGovernorate,
                    icon: const Icon(Icons.location_city_rounded, size: 18),
                    label: Text(
                      AppL10n.pick(
                        'Quick Select Governorate',
                        'اختيار سريع للمحافظة',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF1F4E3D)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(
                      _pickedLocation ??
                          EgyptGovernorates.findByName(_location)
                              .toPickedLocation(),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      AppL10n.tr('Confirm Location'),
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
