import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/service_item.dart';
import '../../data/repositories/home_repository.dart';
import '../../data/repositories/provider_repository.dart';

/// Route: AppRoutes.chooseCraft ('/provider/choose-craft') — matches Frame-8.png / Frame-9.png.
class ChooseCraftScreen extends StatefulWidget {
  const ChooseCraftScreen({super.key});

  @override
  State<ChooseCraftScreen> createState() => _ChooseCraftScreenState();
}

class _ChooseCraftScreenState extends State<ChooseCraftScreen> {
  final TextEditingController _search = TextEditingController();
  String _selected = 'Electrical';
  bool _saving = false;

  static const List<MapEntry<String, IconData>> _crafts =
      <MapEntry<String, IconData>>[
    MapEntry<String, IconData>('Plumbing', Icons.build_rounded),
    MapEntry<String, IconData>('Electrical', Icons.bolt_rounded),
    MapEntry<String, IconData>('Carpentry', Icons.carpenter_rounded),
    MapEntry<String, IconData>('Painting', Icons.brush_rounded),
    MapEntry<String, IconData>('AC Repair', Icons.ac_unit_rounded),
    MapEntry<String, IconData>('Cleaning', Icons.cleaning_services_rounded),
  ];

  int _scIdForCraft(String craft) {
    switch (craft) {
      case 'Plumbing':
        return 1;
      case 'Electrical':
        return 2;
      case 'Carpentry':
        return 3;
      case 'Painting':
        return 4;
      case 'AC Repair':
        return 5;
      case 'Cleaning':
      default:
        return 6;
    }
  }

  Future<void> _continue() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final int scId = _scIdForCraft(_selected);
      final List<HomeService> services =
          await ApiHomeRepository.instance.fetchServices(scId: scId);
      final List<Map<String, dynamic>> payload = services.isNotEmpty
          ? services
              .map(
                (HomeService s) => <String, dynamic>{
                  'se_id': s.seId ?? scId,
                  'prs_ex_years': 5,
                  'prs_price_from': s.minPrice.toDouble(),
                  'prs_price_to': s.maxPrice.toDouble(),
                  'prs_is_active': true,
                },
              )
              .toList()
          : <Map<String, dynamic>>[
              <String, dynamic>{
                'se_id': scId,
                'prs_ex_years': 5,
                'prs_price_from': 150.0,
                'prs_price_to': 300.0,
                'prs_is_active': true,
              },
            ];
      await ApiProviderRepository.instance.saveServices(payload);
      if (!mounted) return;
      Navigator.of(context).pushNamed(AppRoutes.workArea);
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String q = _search.text.trim().toLowerCase();
    final List<MapEntry<String, IconData>> visible = _crafts
        .where((MapEntry<String, IconData> c) =>
            q.isEmpty || c.key.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const San3aBackButton(),
                const SizedBox(height: 10),
                Text(
                  AppL10n.tr('Choose Your Craft'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppL10n.pick(
                    'Select your primary service category\nto start receiving client requests.',
                    'اختر فئة خدمتك الأساسية\nلبدء استقبال طلبات العملاء.',
                  ),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: AppL10n.pick(
                      'Search for your profession...',
                      'ابحث عن مهنتك...',
                    ),
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor: AppColors.emeraldCard,
                    suffixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 15,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.emeraldBorder,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.6,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: GridView.builder(
                    itemCount: visible.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 1.25,
                    ),
                    itemBuilder: (BuildContext context, int i) {
                      final MapEntry<String, IconData> c = visible[i];
                      final bool active = c.key == _selected;
                      return GestureDetector(
                        onTap: () => setState(() => _selected = c.key),
                        child: Container(
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFF06281D)
                                : AppColors.emeraldCard,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: active
                                  ? AppColors.primary
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Stack(
                            children: <Widget>[
                              if (active)
                                const PositionedDirectional(
                                  top: 10,
                                  end: 10,
                                  child: CircleAvatar(
                                    radius: 11,
                                    backgroundColor: AppColors.primary,
                                    child: Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: Color(0xFF052E20),
                                    ),
                                  ),
                                ),
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      c.value,
                                      size: 36,
                                      color: active
                                          ? const Color(0xFFFACC15)
                                          : Colors.white70,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      AppL10n.tr(c.key),
                                      style: TextStyle(
                                        color: active
                                            ? AppColors.primary
                                            : Colors.white,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _continue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryDark,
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
                            AppL10n.tr('Continue'),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
