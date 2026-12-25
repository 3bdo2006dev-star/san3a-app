import 'service_item.dart';

/// Compact summary shown on HomeScreen's active booking card.
class HomeBookingSummary {
  const HomeBookingSummary({
    required this.bookingId,
    required this.service,
    required this.technicianName,
    required this.status,
    required this.progress,
  });

  final String bookingId;
  final String service;
  final String technicianName;
  final String status;

  /// From 0.0 (requested) to 1.0 (completed).
  final double progress;
}

enum QuoteDecision { pending, approved, declined }

class InspectionReport {
  const InspectionReport({
    required this.findings,
    required this.labor,
    required this.materials,
  });

  final String findings;
  final int labor;
  final int materials;

  int get total => labor + materials;
}

class Booking {
  const Booking({
    required this.id,
    required this.service,
    required this.address,
    required this.schedule,
    required this.description,
    this.provider,
    this.report,
    this.decision = QuoteDecision.pending,
    this.needsInspection = false,
    this.isCompleted = false,
    this.userRating,
    this.boId,
    this.seqId,
    this.srId,
    this.seId,
    this.adId,
    this.rawStatus,
    this.price,
    this.paymentMethod,
    this.paymentStatus,
    this.proofUrl,
    this.isCancelled = false,
  });

  final String id;
  final HomeService service;
  final String address;
  final String schedule;
  final String description;
  final String? provider;
  final InspectionReport? report;
  final QuoteDecision decision;
  final bool needsInspection;
  final bool isCompleted;
  final int? userRating;
  final int? boId;
  final int? seqId;
  final int? srId;
  final int? seId;
  final int? adId;
  final String? rawStatus;
  final int? price;
  final String? paymentMethod;
  final String? paymentStatus;
  final String? proofUrl;
  final bool isCancelled;

  String get status {
    if (rawStatus != null) {
      return switch (rawStatus) {
        'pending' || 'direct_pending' || 'open' => 'Request submitted',
        'accepted' => 'Accepted',
        'en_route' => 'On the way',
        'arrived' => 'Technician arrived',
        'in_progress' => 'In Progress',
        'completed' => 'Completed',
        'cancelled' => 'Cancelled',
        _ => rawStatus!,
      };
    }
    if (isCancelled) return 'Cancelled';
    if (isCompleted) return 'Completed';
    if (decision == QuoteDecision.approved) return 'Price approved';
    if (decision == QuoteDecision.declined) return 'Price declined';
    if (report != null) return 'Awaiting price approval';
    if (needsInspection && provider != null) return 'Inspection scheduled';
    return provider == null ? 'Request submitted' : 'Technician assigned';
  }

  double get progress {
    if (rawStatus != null) {
      return switch (rawStatus) {
        'completed' => 1.0,
        'in_progress' => 0.80,
        'arrived' => 0.65,
        'en_route' => 0.50,
        'accepted' => 0.35,
        _ => 0.15,
      };
    }
    if (isCompleted) return 1.0;
    if (decision == QuoteDecision.approved) return 0.75;
    if (report != null) return 0.55;
    if (provider != null) return 0.35;
    return 0.15;
  }

  factory Booking.fromBookingJson(Map<String, dynamic> json) {
    final int? boId = (json['bo_id'] as num?)?.toInt();
    final int? seqId = (json['seq_id'] as num?)?.toInt();
    final int? seId = (json['se_id'] as num?)?.toInt();
    final int? srId = (json['sr_id'] as num?)?.toInt();
    final int? adId = (json['ad_id'] as num?)?.toInt();
    final String statusStr = (json['bo_status'] as String? ?? 'pending').toLowerCase();

    final String provF = (json['provider_f_name'] as String? ?? '').trim();
    final String provRawL = (json['provider_l_name'] as String? ?? '').trim();
    final String provL = provRawL == '-' ? '' : provRawL;
    final String providerName = '$provF $provL'.trim();

    final String seName = (json['se_name'] as String?) ?? 'Home Service';
    final int? amount = (double.tryParse((json['pay_amount'] ?? json['bo_price'] ?? '').toString()))
        ?.round();

    final String scheduled = (json['bo_scheduled_at'] as String?) ??
        (json['bo_created_at'] as String?) ??
        'Scheduled';

    return Booking(
      id: boId != null ? 'SN-$boId' : (json['id'] ?? '').toString(),
      boId: boId,
      seqId: seqId,
      srId: srId,
      seId: seId,
      adId: adId,
      rawStatus: statusStr,
      isCompleted: statusStr == 'completed',
      isCancelled: statusStr == 'cancelled',
      price: amount,
      userRating: (json['rev_rating'] as num?)?.toInt(),
      paymentMethod: json['pay_payment_method'] as String?,
      paymentStatus: json['pay_payment_status'] as String?,
      service: HomeService.fromJson(<String, dynamic>{
        'se_id': seId,
        'se_name': seName,
        'se_base_price': amount ?? 200,
      }),
      address: (json['ad_address_line'] as String?) ??
          (json['ad_area'] as String?) ??
          'Saved Address',
      schedule: _formatSchedule(scheduled),
      description: (json['seq_description'] as String?) ??
          (json['bo_notes'] as String?) ??
          seName,
      provider: providerName.isNotEmpty ? providerName : null,
      report: amount != null
          ? InspectionReport(
              findings: seName,
              labor: amount,
              materials: 0,
            )
          : null,
      decision: statusStr == 'completed'
          ? QuoteDecision.approved
          : QuoteDecision.pending,
    );
  }

  factory Booking.fromRequestJson(Map<String, dynamic> json) {
    final int? seqId = (json['seq_id'] as num?)?.toInt();
    final int? seId = (json['se_id'] as num?)?.toInt();
    final int? adId = (json['ad_id'] as num?)?.toInt();
    final String statusStr = (json['seq_status'] as String? ?? 'open').toLowerCase();
    final String seName = (json['se_name'] as String?) ?? 'Service Request';
    final int? minBudget =
        double.tryParse((json['seq_budget_min'] ?? '').toString())?.round();
    final String date = (json['seq_scheduled_date'] as String?) ?? '';
    final String time = (json['seq_time_from'] as String?) ?? '';
    final String schedule =
        (date.isNotEmpty || time.isNotEmpty) ? '$date $time'.trim() : 'Flexible';

    return Booking(
      id: seqId != null ? 'REQ-$seqId' : '',
      seqId: seqId,
      seId: seId,
      adId: adId,
      rawStatus: statusStr,
      isCompleted: statusStr == 'completed',
      isCancelled: statusStr == 'cancelled',
      price: minBudget,
      service: HomeService.fromJson(<String, dynamic>{
        'se_id': seId,
        'se_name': seName,
        'se_base_price': minBudget ?? 200,
      }),
      address: (json['ad_address_line'] as String?) ?? 'Saved Address',
      schedule: schedule,
      description: (json['seq_description'] as String?) ?? seName,
      provider: null,
      needsInspection: true,
    );
  }

  static String _formatSchedule(String iso) {
    final DateTime? dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    final int h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final String m = dt.minute.toString().padLeft(2, '0');
    final String ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month}/${dt.year}, $h:$m $ampm';
  }

  Booking withDecision(QuoteDecision value) => Booking(
        id: id,
        service: service,
        address: address,
        schedule: schedule,
        description: description,
        provider: provider,
        report: report,
        decision: value,
        needsInspection: needsInspection,
        isCompleted: isCompleted,
        userRating: userRating,
        boId: boId,
        seqId: seqId,
        srId: srId,
        seId: seId,
        adId: adId,
        rawStatus: rawStatus,
        price: price,
        paymentMethod: paymentMethod,
        paymentStatus: paymentStatus,
        proofUrl: proofUrl,
        isCancelled: isCancelled,
      );

  Booking withRating(int stars) => Booking(
        id: id,
        service: service,
        address: address,
        schedule: schedule,
        description: description,
        provider: provider,
        report: report,
        decision: decision,
        needsInspection: needsInspection,
        isCompleted: true,
        userRating: stars,
        boId: boId,
        seqId: seqId,
        srId: srId,
        seId: seId,
        adId: adId,
        rawStatus: 'completed',
        price: price,
        paymentMethod: paymentMethod,
        paymentStatus: paymentStatus,
        proofUrl: proofUrl,
        isCancelled: isCancelled,
      );
}
