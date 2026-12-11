import 'booking.dart';
import 'offer.dart';
import 'service_category.dart';
import 'technician.dart';

/// Aggregated payload for the Home screen.
class HomeData {
  const HomeData({
    required this.location,
    required this.categories,
    required this.offers,
    required this.technicians,
    this.activeBooking,
  });

  final String location;
  final List<ServiceCategory> categories;
  final List<Offer> offers;
  final List<Technician> technicians;
  final HomeBookingSummary? activeBooking;
}
