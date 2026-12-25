import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/location/picked_location.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../core/widgets/san3a_tech_avatar.dart';
import '../../data/models/home_data.dart';
import '../../data/models/service_category.dart';
import '../../data/models/technician.dart';
import '../../data/repositories/home_repository.dart';
import '../../state/account_controller.dart';
import '../../state/home_controller.dart';
import 'widgets/ai_diagnosis_card.dart';

/// Customer Home screen matching Frame 8.png.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    this.onOpenAccountTab,
  });

  final HomeRepository repository;
  final VoidCallback? onOpenAccountTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeController _controller = HomeController(widget.repository);
  String _location = 'El-Mahmoudeya, Beheira';

  static const List<_HomeCategoryItem> _categories = <_HomeCategoryItem>[
    _HomeCategoryItem(
      id: 'plumbing',
      title: 'Plumbing',
      icon: Icons.plumbing_rounded,
      accent: Color(0xFF38BDF8),
    ),
    _HomeCategoryItem(
      id: 'electrical',
      title: 'Electrical',
      icon: Icons.electrical_services_rounded,
      accent: AppColors.primary,
    ),
    _HomeCategoryItem(
      id: 'carpentry',
      title: 'Carpentry',
      icon: Icons.carpenter_rounded,
      accent: AppColors.primary,
    ),
    _HomeCategoryItem(
      id: 'painting',
      title: 'Painting',
      icon: Icons.format_paint_rounded,
      accent: AppColors.primary,
    ),
    _HomeCategoryItem(
      id: 'ac',
      title: 'AC Repair',
      icon: Icons.ac_unit_rounded,
      accent: AppColors.primary,
    ),
    _HomeCategoryItem(
      id: 'cleaning',
      title: 'Cleaning',
      icon: Icons.cleaning_services_rounded,
      accent: AppColors.primary,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller.load().then((_) {
      final String? loc = _controller.data?.location;
      if (mounted && loc != null && loc.isNotEmpty) {
        setState(() => _location = loc);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final Object? picked = await Navigator.of(context).pushNamed(
      AppRoutes.myLocation,
      arguments: _location,
    );
    if (!mounted) return;
    if (picked is PickedLocation) {
      AccountController.instance.setCurrentLocation(picked);
      setState(() => _location = picked.shortLabel);
    } else if (picked is String && picked.trim().isNotEmpty) {
      setState(() => _location = picked.trim());
    }
  }

  void _openAllServices() {
    Navigator.of(context).pushNamed(AppRoutes.categories);
  }

  void _openSearch() {
    Navigator.of(context).pushNamed(AppRoutes.search);
  }

  void _openCategory(String categoryId) {
    Navigator.of(context).pushNamed(
      AppRoutes.categoryTechnicians,
      arguments: categoryId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AccountController account = AccountController.instance;

    return Scaffold(
      body: San3aBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[_controller, account]),
          builder: (BuildContext context, _) {
            final HomeData? data = _controller.data;
            final Technician topTech =
                data != null && data.technicians.isNotEmpty
                    ? data.technicians.first
                    : const Technician(
                        id: 't1',
                        name: 'Ahmed Hassan',
                        profession: 'Electrician',
                        categoryId: 'electrical',
                        rating: 4.9,
                        reviewCount: 120,
                        distanceKm: 1.2,
                        inspectionFee: 150,
                        isVerified: true,
                        completedJobs: 142,
                        area: 'El-Mahmoudeya, Beheira',
                        isAvailable: true,
                        bio:
                            'Specialized in home electrical networks, maintenance, and device repairs.',
                      );
            final bool isArabic = account.locale.languageCode == 'ar';
            final String rawFirst = account.profile.firstName.isNotEmpty
                ? account.profile.firstName
                : 'Youssef';
            final String firstName =
                isArabic && rawFirst == 'Youssef' ? 'يوسف' : rawFirst;
            final String displayLocation =
                isArabic && _location == 'El-Mahmoudeya, Beheira'
                    ? 'أستاد اسوان الرياضي'
                    : _location;

            return SafeArea(
              bottom: false,
              child: CustomScrollView(
                slivers: <Widget>[
                  // Top lighter emerald header
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            const Color(0xFF3E7C64).withValues(alpha: 0.72),
                            const Color(0xFF2B6750).withValues(alpha: 0.45),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // Location + Language pill
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: GestureDetector(
                                  onTap: _pickLocation,
                                  child: Row(
                                    children: <Widget>[
                                      const Icon(
                                        Icons.location_on_rounded,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              AppL10n.pick(
                                                  'Your Location', 'موقعك'),
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withValues(alpha: 0.8),
                                                fontSize: 11.5,
                                              ),
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: <Widget>[
                                                Flexible(
                                                  child: Text(
                                                    displayLocation,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(
                                                  Icons
                                                      .keyboard_arrow_down_rounded,
                                                  color: Colors.white,
                                                  size: 18,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => account.setLocale(
                                  isArabic
                                      ? const Locale('en')
                                      : const Locale('ar'),
                                ),
                                child: Container(
                                  height: 36,
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF063A29),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.primary,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      _LangPill(
                                        label: 'ع',
                                        active: isArabic,
                                      ),
                                      _LangPill(
                                        label: 'EN',
                                        active: !isArabic,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Greeting + Avatar
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      AppL10n.welcomeUser(firstName),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AppL10n.tr(
                                          'What service do you need today?'),
                                      style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.85),
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: widget.onOpenAccountTab,
                                child: CircleAvatar(
                                  radius: 23,
                                  backgroundColor: AppColors.primary,
                                  child: Text(
                                    firstName.isNotEmpty
                                        ? firstName[0].toUpperCase()
                                        : 'Y',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          // White Search Pill
                          GestureDetector(
                            onTap: _openSearch,
                            child: Container(
                              height: 50,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(26),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      AppL10n.tr(
                                        'Search for plumber, electrician...',
                                      ),
                                      style: const TextStyle(
                                        color: Color(0xFF94A3B8),
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.search_rounded,
                                    color: Color(0xFF94A3B8),
                                    size: 24,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Categories Header + Grid
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        children: <Widget>[
                          AiDiagnosisCard(
                            onStart: () => Navigator.of(context)
                                .pushNamed(AppRoutes.aiDiagnosis),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(
                                AppL10n.tr('Categories'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              GestureDetector(
                                onTap: _openAllServices,
                                child: Text(
                                  AppL10n.pick('View All', 'عرض الكل'),
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _categories.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio: 0.96,
                            ),
                            itemBuilder: (BuildContext context, int i) {
                              final _HomeCategoryItem item = _categories[i];
                              return GestureDetector(
                                onTap: () => _openCategory(item.id),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      Icon(
                                        item.icon,
                                        size: 38,
                                        color: const Color(0xFF1F2937),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        AppL10n.tr(item.title),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF0F2A23),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 24),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              AppL10n.tr('Top Rated'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pushNamed(
                              AppRoutes.technicianDetails,
                              arguments: topTech,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 18,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: <Widget>[
                                  const San3aTechAvatar(size: 56),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          isArabic &&
                                                  topTech.name == 'Ahmed Hassan'
                                              ? 'أحمد حسن'
                                              : topTech.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF0F2A23),
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: <Widget>[
                                            Flexible(
                                              child: Text(
                                                '${AppL10n.tr(topTech.profession)} • ',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Color(0xFF64748B),
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            const Icon(
                                              Icons.star_rounded,
                                              color: AppColors.star,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 2),
                                            Text(
                                              topTech.rating.toStringAsFixed(1),
                                              style: const TextStyle(
                                                color: Color(0xFF475569),
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    onPressed: () =>
                                        Navigator.of(context).pushNamed(
                                      AppRoutes.createRequest,
                                      arguments: <String, Object?>{
                                        'provider': topTech.name,
                                        'technician': topTech,
                                        'fee': topTech.inspectionFee,
                                      },
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Text(
                                      AppL10n.tr('Book Now'),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LangPill extends StatelessWidget {
  const _LangPill({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? const Color(0xFF063A29) : Colors.white70,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _HomeCategoryItem {
  const _HomeCategoryItem({
    required this.id,
    required this.title,
    required this.icon,
    required this.accent,
  });

  final String id;
  final String title;
  final IconData icon;
  final Color accent;
}

// Keep ServiceCategory import referenced cleanly if needed
typedef UnusedCategoryRef = ServiceCategory;
