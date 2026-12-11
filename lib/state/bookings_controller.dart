import 'package:flutter/foundation.dart';

import '../core/network/realtime_service.dart';
import '../data/models/booking.dart';
import '../data/models/service_item.dart';
import '../data/repositories/booking_repository.dart';

class BookingsController extends ChangeNotifier {
  BookingsController._() {
    RealtimeService.instance.addBookingStatusListener(_onBookingStatusEvent);
  }

  static final BookingsController instance = BookingsController._();

  final ApiBookingRepository _repository = ApiBookingRepository.instance;

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<HomeService> get services => _repository.getServices();
  List<Booking> get bookings => _repository.getBookings();

  void _onBookingStatusEvent(Map<String, dynamic> _) {
    load();
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await Future.wait<void>(<Future<void>>[
        _repository.fetchServices(),
        _repository.fetchBookings(),
      ]);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadServices() async {
    try {
      await _repository.fetchServices();
      notifyListeners();
    } catch (_) {
      // Keep cached services if network fails.
    }
  }

  Booking? findById(String id) => _repository.findById(id);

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
    final Booking created = await _repository.createServiceRequest(
      seId: seId,
      adId: adId,
      srId: srId,
      description: description,
      scheduledDate: scheduledDate,
      timeFrom: timeFrom,
      timeTo: timeTo,
      budgetMin: budgetMin,
      budgetMax: budgetMax,
      serviceObj: serviceObj,
      addressLabel: addressLabel,
      providerName: providerName,
    );
    notifyListeners();
    return created;
  }

  Future<void> submitReview(
    int boId, {
    required int rating,
    String? comment,
  }) async {
    await _repository.submitReview(boId, rating: rating, comment: comment);
    await load();
  }

  Future<void> cancelBooking(int boId, {required String reason}) async {
    await _repository.cancelBooking(boId, reason: reason);
    await load();
  }

  Future<Map<String, dynamic>> payBooking(
    int boId, {
    required String method,
  }) async {
    final Map<String, dynamic> res =
        await _repository.payBooking(boId, method: method);
    await load();
    return res;
  }

  Booking createRequest({
    required HomeService service,
    required String address,
    required String description,
    String schedule = 'Tomorrow, 11:00 AM',
    String? provider,
    bool needsInspection = true,
  }) {
    final Booking created = _repository.createRequest(
      service: service,
      address: address,
      description: description,
      schedule: schedule,
      provider: provider,
      needsInspection: needsInspection,
    );
    notifyListeners();
    return created;
  }

  void saveBooking(Booking booking) {
    _repository.saveBooking(booking);
    notifyListeners();
  }
}
