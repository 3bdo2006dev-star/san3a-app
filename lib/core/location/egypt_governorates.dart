import 'package:material_ui/material_ui.dart';

import '../localization/app_localizations.dart';
import '../theme/app_colors.dart';
import 'picked_location.dart';

@immutable
class EgyptGovernorate {
  const EgyptGovernorate({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.lat,
    required this.lng,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final double lat;
  final double lng;

  String get localizedName => AppL10n.isAr ? nameAr : nameEn;

  PickedLocation toPickedLocation({String? areaDetail, int? radiusKm}) {
    final String detail = (areaDetail ?? '').trim();
    final String formatted = detail.isNotEmpty
        ? '$detail${AppL10n.isAr ? '، ' : ', '}$localizedName'
        : localizedName;
    return PickedLocation(
      latitude: lat,
      longitude: lng,
      addressLine: detail.isNotEmpty ? detail : nameEn,
      area: detail.isNotEmpty ? detail : nameEn,
      city: nameEn,
      formattedAddress: formatted,
      radiusKm: radiusKm,
    );
  }
}

abstract final class EgyptGovernorates {
  static const List<EgyptGovernorate> all = <EgyptGovernorate>[
    EgyptGovernorate(
        id: 'cairo',
        nameEn: 'Cairo',
        nameAr: 'القاهرة',
        lat: 30.0444,
        lng: 31.2357),
    EgyptGovernorate(
        id: 'giza',
        nameEn: 'Giza',
        nameAr: 'الجيزة',
        lat: 30.0131,
        lng: 31.2089),
    EgyptGovernorate(
        id: 'alexandria',
        nameEn: 'Alexandria',
        nameAr: 'الإسكندرية',
        lat: 31.2001,
        lng: 29.9187),
    EgyptGovernorate(
        id: 'qalyubia',
        nameEn: 'Qalyubia',
        nameAr: 'القليوبية',
        lat: 30.4660,
        lng: 31.1848),
    EgyptGovernorate(
        id: 'dakahlia',
        nameEn: 'Dakahlia',
        nameAr: 'الدقهلية',
        lat: 31.0409,
        lng: 31.3785),
    EgyptGovernorate(
        id: 'sharqia',
        nameEn: 'Sharqia',
        nameAr: 'الشرقية',
        lat: 30.5877,
        lng: 31.5020),
    EgyptGovernorate(
        id: 'gharbia',
        nameEn: 'Gharbia',
        nameAr: 'الغربية',
        lat: 30.7865,
        lng: 31.0004),
    EgyptGovernorate(
        id: 'monufia',
        nameEn: 'Monufia',
        nameAr: 'المنوفية',
        lat: 30.5503,
        lng: 31.0106),
    EgyptGovernorate(
        id: 'beheira',
        nameEn: 'Beheira',
        nameAr: 'البحيرة',
        lat: 31.0409,
        lng: 30.4698),
    EgyptGovernorate(
        id: 'kafr_el_sheikh',
        nameEn: 'Kafr El Sheikh',
        nameAr: 'كفر الشيخ',
        lat: 31.1107,
        lng: 30.9388),
    EgyptGovernorate(
        id: 'damietta',
        nameEn: 'Damietta',
        nameAr: 'دمياط',
        lat: 31.4175,
        lng: 31.8144),
    EgyptGovernorate(
        id: 'port_said',
        nameEn: 'Port Said',
        nameAr: 'بورسعيد',
        lat: 31.2653,
        lng: 32.3019),
    EgyptGovernorate(
        id: 'ismailia',
        nameEn: 'Ismailia',
        nameAr: 'الإسماعيلية',
        lat: 30.5965,
        lng: 32.2715),
    EgyptGovernorate(
        id: 'suez',
        nameEn: 'Suez',
        nameAr: 'السويس',
        lat: 29.9668,
        lng: 32.5498),
    EgyptGovernorate(
        id: 'fayoum',
        nameEn: 'Fayoum',
        nameAr: 'الفيوم',
        lat: 29.3084,
        lng: 30.8428),
    EgyptGovernorate(
        id: 'beni_suef',
        nameEn: 'Beni Suef',
        nameAr: 'بني سويف',
        lat: 29.0661,
        lng: 31.0994),
    EgyptGovernorate(
        id: 'minya',
        nameEn: 'Minya',
        nameAr: 'المنيا',
        lat: 28.0871,
        lng: 30.7618),
    EgyptGovernorate(
        id: 'assiut',
        nameEn: 'Assiut',
        nameAr: 'أسيوط',
        lat: 27.1783,
        lng: 31.1859),
    EgyptGovernorate(
        id: 'sohag',
        nameEn: 'Sohag',
        nameAr: 'سوهاج',
        lat: 26.5569,
        lng: 31.6948),
    EgyptGovernorate(
        id: 'qena', nameEn: 'Qena', nameAr: 'قنا', lat: 26.1551, lng: 32.7160),
    EgyptGovernorate(
        id: 'luxor',
        nameEn: 'Luxor',
        nameAr: 'الأقصر',
        lat: 25.6872,
        lng: 32.6396),
    EgyptGovernorate(
        id: 'aswan',
        nameEn: 'Aswan',
        nameAr: 'أسوان',
        lat: 24.0889,
        lng: 32.8998),
    EgyptGovernorate(
        id: 'red_sea',
        nameEn: 'Red Sea',
        nameAr: 'البحر الأحمر',
        lat: 27.2579,
        lng: 33.8116),
    EgyptGovernorate(
        id: 'new_valley',
        nameEn: 'New Valley',
        nameAr: 'الوادي الجديد',
        lat: 25.4474,
        lng: 30.5460),
    EgyptGovernorate(
        id: 'matrouh',
        nameEn: 'Matrouh',
        nameAr: 'مطروح',
        lat: 31.3543,
        lng: 27.2373),
    EgyptGovernorate(
        id: 'north_sinai',
        nameEn: 'North Sinai',
        nameAr: 'شمال سيناء',
        lat: 31.1321,
        lng: 33.8033),
    EgyptGovernorate(
        id: 'south_sinai',
        nameEn: 'South Sinai',
        nameAr: 'جنوب سيناء',
        lat: 28.2417,
        lng: 33.6176),
  ];

  static EgyptGovernorate findByName(String? raw) {
    if (raw == null || raw.trim().isEmpty) return all.first;
    final String q = raw.trim().toLowerCase();
    for (final EgyptGovernorate g in all) {
      if (g.nameEn.toLowerCase() == q ||
          g.nameAr == raw.trim() ||
          q.contains(g.nameEn.toLowerCase()) ||
          raw.contains(g.nameAr)) {
        return g;
      }
    }
    return all.first;
  }

  static Future<EgyptGovernorate?> showPicker(
    BuildContext context, {
    String? selectedName,
  }) {
    return showModalBottomSheet<EgyptGovernorate>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext ctx) => _GovernoratePickerSheet(
        selectedName: selectedName,
      ),
    );
  }
}

class _GovernoratePickerSheet extends StatefulWidget {
  const _GovernoratePickerSheet({this.selectedName});

  final String? selectedName;

  @override
  State<_GovernoratePickerSheet> createState() =>
      _GovernoratePickerSheetState();
}

class _GovernoratePickerSheetState extends State<_GovernoratePickerSheet> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String q = _query.trim().toLowerCase();
    final List<EgyptGovernorate> filtered = q.isEmpty
        ? EgyptGovernorates.all
        : EgyptGovernorates.all.where((EgyptGovernorate g) {
            return g.nameEn.toLowerCase().contains(q) ||
                g.nameAr.contains(_query.trim());
          }).toList();

    final EgyptGovernorate current =
        EgyptGovernorates.findByName(widget.selectedName);

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            MediaQuery.viewInsetsOf(context).bottom + 12,
          ),
          child: Column(
            children: <Widget>[
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                AppL10n.pick('Select Governorate', 'اختر المحافظة'),
                style: const TextStyle(
                  color: Color(0xFF0F2A23),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _search,
                onChanged: (String v) => setState(() => _query = v),
                style: const TextStyle(color: Color(0xFF0F2A23)),
                decoration: InputDecoration(
                  hintText: AppL10n.pick(
                    'Search governorate...',
                    'ابحث عن المحافظة...',
                  ),
                  hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: Color(0xFF64748B),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  itemBuilder: (BuildContext context, int i) {
                    final EgyptGovernorate g = filtered[i];
                    final bool isSelected =
                        widget.selectedName != null && (g.id == current.id);
                    return ListTile(
                      leading: Icon(
                        Icons.location_city_rounded,
                        color: isSelected
                            ? AppColors.primary
                            : const Color(0xFF64748B),
                      ),
                      title: Text(
                        g.localizedName,
                        style: TextStyle(
                          color: const Color(0xFF0F2A23),
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        AppL10n.isAr ? g.nameEn : g.nameAr,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 12.5,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.primary,
                            )
                          : null,
                      onTap: () => Navigator.of(context).pop(g),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
