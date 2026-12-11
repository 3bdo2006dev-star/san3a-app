import '../../core/network/api_client.dart';
import '../mock/mock_bookings_data.dart';
import '../models/booking.dart';
import '../models/service_item.dart';

/// Contract for service catalog, booking creation, and inspection quote decisions.
abstract interface class BookingRepository {
  List<HomeService> getServices();
  List<Booking> getBookings();
  Booking? findById(String id);
  Booking createRequest({
    required HomeService service,
    required String address,
    required String description,
    String schedule = 'Tomorrow, 11:00 AM',
    String? provider,
    bool needsInspection = true,
  });
  void saveBooking(Booking booking);
}

class ApiBookingRepository implements BookingRepository {
  ApiBookingRepository._();

  static final ApiBookingRepository instance = ApiBookingRepository._();

  final ApiClient _api = ApiClient.instance;
  List<HomeService> _services = <HomeService>[];
  List<Booking> _bookings = <Booking>[];

  Future<List<HomeService>> fetchServices({int? scId}) async {
    final res = await _api.get(
      '/services',
      queryParameters: <String, dynamic>{if (scId != null) 'sc_id': scId},
    );
    final List<Map<String, dynamic>> rows = ApiClient.extractList(res);
    _services =
        rows.map((Map<String, dynamic> r) => HomeService.fromJson(r)).toList();
    return List<HomeService>.unmodifiable(_services);
  }

  Future<List<Booking>> fetchBookings() async {
    final List<dynamic> responses = await Future.wait<dynamic>(<Future<dynamic>>[
      _api.get('/bookings', queryParameters: <String, dynamic>{'limit': 50}),
      _api.get('/requests', queryParameters: <String, dynamic>{
        'status': 'open',
        'limit': 30,
      }),
    ]);

    final List<Map<String, dynamic>> bookingRows =
        ApiClient.extractList(responses[0]);
    final List<Map<String, dynamic>> openReqRows =
        ApiClient.extractList(responses[1]);

    final List<Booking> mapped = <Booking>[
      ...bookingRows.map((Map<String, dynamic> r) => Booking.fromBookingJson(r)),
      ...openReqRows.map((Map<String, dynamic> r) => Booking.fromRequestJson(r)),
    ];
    _bookings = mapped;
    return List<Booking>.unmodifiable(_bookings);
  }

  Future<Booking> fetchBookingDetail(int boId) async {
    final res = await _api.get('/bookings/$boId');
    final Map<String, dynamic> data = ApiClient.extractMap(res);
    return Booking.fromBookingJson(data);
  }

  Future<Map<String, dynamic>> fetchInvoice(int boId) async {
    final res = await _api.get('/bookings/$boId/invoice');
    return ApiClient.extractMap(res);
  }

  Future<Booking> createServiceRequest({
    required int seId,
    required int adId,
    int? srId,
    String? description,
    String? scheduledDate,
    String? timeFrom,
    String? timeTo,
    double? budgetMin,
    double? budgetMax,
    HomeService? serviceObj,
    String addressLabel = 'Saved Address',
    String? providerName,
  }) async {
    final res = await _api.post(
      '/requests',
      data: <String, dynamic>{
        'se_id': seId,
        'ad_id': adId,
        if (srId != null) 'sr_id': srId,
        if (description != null && description.isNotEmpty)
          'seq_description': description,
        if (scheduledDate != null) 'seq_scheduled_date': scheduledDate,
        if (timeFrom != null) 'seq_time_from': timeFrom,
        if (timeTo != null) 'seq_time_to': timeTo,
        if (budgetMin != null) 'seq_budget_min': budgetMin,
        if (budgetMax != null) 'seq_budget_max': budgetMax,
      },
    );
    final Map<String, dynamic> data = ApiClient.extractMap(res);
    final Map<String, dynamic>? bookingJson = data['booking'] is Map
        ? Map<String, dynamic>.from(data['booking'] as Map)
        : null;
    final Map<String, dynamic> reqJson = data['request'] is Map
        ? Map<String, dynamic>.from(data['request'] as Map)
        : <String, dynamic>{};

    final Booking created = bookingJson != null
        ? Booking.fromBookingJson(<String, dynamic>{
            ...bookingJson,
            if (serviceObj != null) 'se_name': serviceObj.name,
            if (providerName != null) 'provider_f_name': providerName,
            'ad_address_line': addressLabel,
            'seq_description': description ?? '',
          })
        : Booking.fromRequestJson(<String, dynamic>{
            ...reqJson,
            if (serviceObj != null) 'se_name': serviceObj.name,
            'ad_address_line': addressLabel,
          });

    _bookings.insert(0, created);
    return created;
  }

  Future<void> cancelBooking(
    int boId, {
    required String reason,
    String? description,
  }) async {
    await _api.post(
      '/bookings/$boId/cancel',
      data: <String, dynamic>{
        'can_reason': reason,
        if (description != null) 'can_description': description,
      },
    );
  }

  Future<Map<String, dynamic>> payBooking(
    int boId, {
    required String method,
  }) async {
    final String idempKey =
        'san3a-$boId-${DateTime.now().millisecondsSinceEpoch}';
    final res = await _api.post(
      '/bookings/$boId/pay',
      data: <String, dynamic>{'pay_payment_method': method},
      headers: <String, dynamic>{'Idempotency-Key': idempKey},
    );
    return ApiClient.extractMap(res);
  }

  Future<void> submitReview(
    int boId, {
    required int rating,
    String? comment,
  }) async {
    await _api.post(
      '/bookings/$boId/review',
      data: <String, dynamic>{
        'rev_rating': rating,
        if (comment != null && comment.trim().isNotEmpty)
          'rev_comment': comment.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> acceptOffer(int prId) async {
    final res = await _api.post('/offers/$prId/accept');
    return ApiClient.extractMap(res);
  }

  Future<Map<String, dynamic>> requestCallSession(int boId) async {
    final res = await _api.post('/bookings/$boId/call-session');
    return ApiClient.extractMap(res);
  }

  @override
  List<HomeService> getServices() => List<HomeService>.unmodifiable(_services);

  @override
  List<Booking> getBookings() => List<Booking>.unmodifiable(_bookings);

  @override
  Booking? findById(String id) {
    for (final Booking item in _bookings) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Booking createRequest({
    required HomeService service,
    required String address,
    required String description,
    String schedule = 'Tomorrow, 11:00 AM',
    String? provider,
    bool needsInspection = true,
  }) {
    final Booking fallback = Booking(
      id: 'SN-${DateTime.now().millisecondsSinceEpoch}',
      service: service,
      address: address,
      schedule: schedule,
      description: description,
      provider: provider,
      needsInspection: needsInspection,
    );
    _bookings.insert(0, fallback);
    return fallback;
  }

  @override
  void saveBooking(Booking booking) {
    final int index =
        _bookings.indexWhere((Booking item) => item.id == booking.id);
    if (index != -1) {
      _bookings[index] = booking;
    } else {
      _bookings.insert(0, booking);
    }
  }
}

class MockBookingRepository implements BookingRepository {
  MockBookingRepository._();

  static final MockBookingRepository instance = MockBookingRepository._();

  final List<Booking> _bookings =
      List<Booking>.of(MockBookingsData.initialBookings);
  int _nextId = 1026;

  @override
  List<HomeService> getServices() => MockBookingsData.services;

  @override
  List<Booking> getBookings() => List<Booking>.unmodifiable(_bookings);

  @override
  Booking? findById(String id) {
    for (final Booking item in _bookings) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Booking createRequest({
    required HomeService service,
    required String address,
    required String description,
    String schedule = 'Tomorrow, 11:00 AM',
    String? provider,
    bool needsInspection = true,
  }) {
    final Booking booking = Booking(
      id: 'SN-${_nextId++}',
      service: service,
      address: address,
      schedule: schedule,
      description: description,
      provider: provider ?? 'Matched locally (Pending acceptance)',
      needsInspection: needsInspection,
      report: needsInspection
          ? null
          : InspectionReport(
              findings: 'Preliminary AI-estimated scope: $description',
              labor: service.minPrice,
              materials: ((service.maxPrice - service.minPrice) / 2).round(),
            ),
    );
    _bookings.insert(0, booking);
    return booking;
  }

  @override
  void saveBooking(Booking booking) {
    final int index =
        _bookings.indexWhere((Booking item) => item.id == booking.id);
    if (index != -1) {
      _bookings[index] = booking;
    } else {
      _bookings.insert(0, booking);
    }
  }
}
