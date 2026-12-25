import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/app_button.dart';
import '../../data/models/booking.dart';
import '../../data/models/chat_models.dart';
import '../../data/repositories/booking_repository.dart';
import '../../state/bookings_controller.dart';
import '../../state/chat_controller.dart';
import 'widgets/detail_widgets.dart';

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({super.key, required this.booking});

  final Booking booking;

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  late Booking _booking;

  @override
  void initState() {
    super.initState();
    _booking = BookingsController.instance.findById(widget.booking.id) ??
        widget.booking;
    _refreshDetail();
  }

  Future<void> _refreshDetail() async {
    final int? boId = _booking.boId;
    if (boId == null) return;
    try {
      final Booking fresh =
          await ApiBookingRepository.instance.fetchBookingDetail(boId);
      if (!mounted) return;
      setState(() => _booking = fresh);
    } catch (_) {}
  }

  Future<void> _openReport() async {
    final QuoteDecision? decision = await Navigator.pushNamed<QuoteDecision>(
      context,
      AppRoutes.inspectionReport,
      arguments: _booking,
    );
    if (!mounted || decision == null) return;
    setState(() => _booking = _booking.withDecision(decision));
    BookingsController.instance.saveBooking(_booking);
    showMessage(context, _booking.status);
  }

  Future<void> _rateBooking() async {
    int selectedStars = 5;
    final int? stars = await showDialog<int>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
          title: Text(
              AppL10n.pick('Rate completed service', 'تقييم الخدمة المكتملة')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                AppL10n.pick(
                  'How was your experience with ${_booking.provider ?? 'the technician'}?',
                  'كيف كانت تجربتك مع ${_booking.provider ?? 'الفني'}؟',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(5, (int i) {
                  final int star = i + 1;
                  return IconButton(
                    onPressed: () => setDialogState(() => selectedStars = star),
                    icon: Icon(
                      star <= selectedStars
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: AppColors.star,
                      size: AppSizes.iconLg,
                    ),
                  );
                }),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppL10n.pick('Cancel', 'إلغاء')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, selectedStars),
              child: Text(AppL10n.pick('Submit review', 'إرسال التقييم')),
            ),
          ],
        ),
      ),
    );
    if (stars == null || !mounted) return;
    if (_booking.boId != null) {
      try {
        await BookingsController.instance.submitReview(
          _booking.boId!,
          rating: stars,
        );
      } catch (e) {
        if (!mounted) return;
        showMessage(context, e.toString(), isError: true);
        return;
      }
    }
    if (!mounted) return;
    setState(() => _booking = _booking.withRating(stars));
    BookingsController.instance.saveBooking(_booking);
    showMessage(
      context,
      AppL10n.pick(
        'Thank you! Submitted $stars★ verified review.',
        'شكراً لك! تم إرسال تقييمك ($stars★) الموثق.',
      ),
    );
  }

  Future<void> _cancelBooking() async {
    if (_booking.boId == null) return;
    final bool confirmed = await showConfirmDialog(
      context,
      title: AppL10n.pick('Cancel booking?', 'إلغاء الحجز؟'),
      message: AppL10n.pick(
        'Are you sure you want to cancel this booking?',
        'هل أنت متأكد من إلغاء هذا الحجز؟',
      ),
      confirmLabel: AppL10n.pick('Cancel Booking', 'تأكيد الإلغاء'),
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await BookingsController.instance.cancelBooking(
        _booking.boId!,
        reason: 'Cancelled by customer',
      );
      if (!mounted) return;
      showMessage(
        context,
        AppL10n.pick('Booking cancelled', 'تم إلغاء الحجز'),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    }
  }

  Future<void> _openChat() async {
    if (_booking.boId == null) return;
    try {
      final ChatThread thread = await ChatController.instance.openBookingThread(
        boId: _booking.boId!,
        peerName: _booking.provider,
        profession: _booking.service.name,
      );
      if (!mounted) return;
      Navigator.of(context).pushNamed(AppRoutes.chatRoom, arguments: thread);
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget? action;
    if (_booking.report != null &&
        _booking.decision == QuoteDecision.pending &&
        !_booking.isCompleted) {
      action = AppButton(
        label: AppL10n.pick('View inspection report', 'عرض تقرير الفحص'),
        icon: Icons.assignment_outlined,
        onPressed: _openReport,
      );
    } else if ((_booking.isCompleted ||
            _booking.decision == QuoteDecision.approved) &&
        _booking.userRating == null &&
        _booking.boId != null) {
      action = AppButton(
        label: AppL10n.pick('Complete & rate technician', 'إنهاء وتقييم الفني'),
        icon: Icons.star_outline,
        onPressed: _rateBooking,
      );
    } else if (_booking.boId != null &&
        !_booking.isCompleted &&
        !_booking.isCancelled &&
        _booking.rawStatus != 'in_progress') {
      action = Row(
        children: <Widget>[
          Expanded(
            child: AppButton(
              label: AppL10n.tr('Chat'),
              icon: Icons.chat_bubble_outline,
              onPressed: _openChat,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: AppButton(
              label: AppL10n.pick('Cancel', 'إلغاء'),
              icon: Icons.cancel_outlined,
              variant: AppButtonVariant.outlined,
              onPressed: _cancelBooking,
            ),
          ),
        ],
      );
    }

    return DetailsPage(
      title: AppL10n.tr('Booking Details'),
      action: action,
      children: <Widget>[
        Text(
          AppL10n.tr(_booking.service.name),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text(
            AppL10n.pick('Booking #${_booking.id}', 'طلب رقم #${_booking.id}')),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: StatusChip(AppL10n.tr(_booking.status)),
        ),
        const SizedBox(height: AppSpacing.lg),
        DetailSection(
          title: AppL10n.pick('Request information', 'معلومات الطلب'),
          children: <Widget>[
            DetailLine(
              label: AppL10n.pick('Address', 'العنوان'),
              value: AppL10n.tr(_booking.address),
              icon: Icons.location_on_outlined,
            ),
            DetailLine(
              label: AppL10n.pick('Schedule', 'الموعد'),
              value: AppL10n.tr(_booking.schedule),
              icon: Icons.calendar_today_outlined,
            ),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            Text(AppL10n.tr(_booking.description)),
          ],
        ),
        DetailSection(
          title: AppL10n.pick('Assigned technician', 'الفني المعيّن'),
          children: <Widget>[
            DetailLine(
              label: AppL10n.pick('Technician', 'الفني'),
              value: _booking.provider != null
                  ? AppL10n.tr(_booking.provider!)
                  : AppL10n.pick('Not assigned yet', 'لم يتم التعيين بعد'),
              icon: Icons.person_outline,
            ),
            Text(
              AppL10n.pick(
                'Matched via SAN3A location-based dispatching.',
                'تمت المطابقة عبر نظام SAN3A لتوزيع الطلبات حسب الموقع.',
              ),
            ),
          ],
        ),
        DetailSection(
          title: AppL10n.pick('Pricing', 'التسعير'),
          children: <Widget>[
            DetailLine(
              label: AppL10n.pick('Estimated cost', 'التكلفة التقديرية'),
              value: AppL10n.tr(_booking.service.estimate),
            ),
            if (_booking.report != null)
              DetailLine(
                label: AppL10n.pick('Final quote', 'عرض السعر النهائي'),
                value: AppL10n.egpAmount(_booking.report!.total),
              )
            else
              Text(
                AppL10n.pick(
                  'Inspection report is not available yet.',
                  'تقرير الفحص غير متاح بعد.',
                ),
              ),
            if (_booking.userRating != null)
              DetailLine(
                label: AppL10n.pick('Your verified rating', 'تقييمك الموثق'),
                value: '${_booking.userRating} / 5 ★',
                icon: Icons.verified_outlined,
              ),
          ],
        ),
      ],
    );
  }
}
