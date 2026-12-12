import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../core/widgets/san3a_tech_avatar.dart';
import '../../data/models/booking.dart';
import '../../state/account_controller.dart';
import '../../state/bookings_controller.dart';

/// My Orders tab matching Frame 12.png (Upcoming) and completed.png (Completed).
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  bool _showCompleted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) BookingsController.instance.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final BookingsController controller = BookingsController.instance;

    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: controller,
            builder: (BuildContext context, _) {
              final List<Booking> upcoming = controller.bookings
                  .where((Booking b) => !b.isCompleted)
                  .toList();
              final List<Booking> completed = controller.bookings
                  .where((Booking b) => b.isCompleted)
                  .toList();

              return Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                    child: Center(
                      child: Text(
                        AppL10n.tr('My Orders'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _TabPill(
                            label: AppL10n.tr('Upcoming'),
                            active: !_showCompleted,
                            onTap: () =>
                                setState(() => _showCompleted = false),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _TabPill(
                            label: AppL10n.tr('Completed'),
                            active: _showCompleted,
                            onTap: () => setState(() => _showCompleted = true),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Expanded(
                    child: controller.isLoading && controller.bookings.isEmpty
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: controller.load,
                            child: _showCompleted
                                ? _CompletedList(completed: completed)
                                : _UpcomingList(upcoming: upcoming),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF64748B),
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _UpcomingList extends StatelessWidget {
  const _UpcomingList({required this.upcoming});

  final List<Booking> upcoming;

  @override
  Widget build(BuildContext context) {
    final List<Booking> items = upcoming.isNotEmpty
        ? upcoming
        : <Booking>[];

    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          SizedBox(
            height: 280,
            child: Center(
              child: Text(
                AppL10n.pick('No upcoming orders', 'لا توجد طلبات قادمة'),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (BuildContext context, int i) {
        final Booking b = items[i];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                child: Row(
                  children: <Widget>[
                    const San3aTechAvatar(size: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            AppL10n.isAr &&
                                    (b.provider ?? 'Ahmed Hassan') ==
                                        'Ahmed Hassan'
                                ? 'أحمد حسن'
                                : (b.provider ?? 'Ahmed Hassan'),
                            style: const TextStyle(
                              color: Color(0xFF0F2A23),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${AppL10n.tr(b.service.name)} • ${AppL10n.tr(b.schedule)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF08A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        AppL10n.tr(b.status),
                        style: const TextStyle(
                          color: Color(0xFFB45309),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              InkWell(
                onTap: () => Navigator.of(context).pushNamed(
                  AppRoutes.bookingDetails,
                  arguments: b,
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: Center(
                    child: Text(
                      AppL10n.tr('View Details'),
                      style: const TextStyle(
                        color: Color(0xFF0284C7),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CompletedList extends StatelessWidget {
  const _CompletedList({required this.completed});

  final List<Booking> completed;

  @override
  Widget build(BuildContext context) {
    if (completed.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          SizedBox(
            height: 280,
            child: Center(
              child: Text(
                AppL10n.pick('No completed orders yet', 'لا توجد طلبات مكتملة بعد'),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      );
    }

    final String clientName =
        AccountController.instance.profile.fullName.isNotEmpty
            ? AccountController.instance.profile.fullName
            : 'Customer';

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      itemCount: completed.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (BuildContext context, int i) {
        final Booking b = completed[i];
        final String providerName = b.provider ?? 'Craftsman';
        final String priceStr =
            '${b.price ?? b.report?.total ?? b.service.minPrice} EGP';
        return GestureDetector(
          onTap: () => Navigator.of(context).pushNamed(
            AppRoutes.invoiceSummary,
            arguments: <String, Object?>{
              if (b.boId != null) 'boId': b.boId,
              'client': clientName,
              'service': b.service.name,
              'price': priceStr,
            },
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const San3aTechAvatar(size: 52),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              AppL10n.tr(providerName),
                              style: const TextStyle(
                                color: Color(0xFF0F2A23),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppL10n.tr(b.service.name),
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          AppL10n.tr(b.status),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        b.schedule,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        priceStr,
                        style: const TextStyle(
                          color: Color(0xFF0F2A23),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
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
    );
  }
}
