import 'package:material_ui/material_ui.dart';

import '../models/booking.dart';
import '../models/home_data.dart';
import '../models/offer.dart';
import '../models/service_category.dart';
import '../models/technician.dart';

/// Dummy data for Home, Search, and Categories (no APIs / no database).
abstract final class MockHomeData {
  static const HomeData data = HomeData(
    location: 'Nasr City, Cairo',
    activeBooking: HomeBookingSummary(
      bookingId: 'SN-1024',
      service: 'Plumbing — Kitchen sink leak',
      technicianName: 'Mahmoud Hassan',
      status: 'Awaiting price approval',
      progress: 0.55,
    ),
    categories: categories,
    offers: offers,
    technicians: technicians,
  );

  static const List<ServiceCategory> categories = <ServiceCategory>[
    ServiceCategory(id: 'plumbing', name: 'Plumbing', icon: Icons.plumbing),
    ServiceCategory(
      id: 'electricity',
      name: 'Electrical',
      icon: Icons.electrical_services,
    ),
    ServiceCategory(id: 'carpentry', name: 'Carpentry', icon: Icons.carpenter),
    ServiceCategory(
      id: 'painting',
      name: 'Painting',
      icon: Icons.format_paint,
    ),
    ServiceCategory(id: 'ac', name: 'AC Repair', icon: Icons.ac_unit),
    ServiceCategory(
      id: 'cleaning',
      name: 'Cleaning',
      icon: Icons.cleaning_services,
    ),
    ServiceCategory(
      id: 'appliances',
      name: 'Appliances',
      icon: Icons.kitchen,
    ),
    ServiceCategory(id: 'gardening', name: 'Gardening', icon: Icons.yard),
  ];

  static const List<Offer> offers = <Offer>[
    Offer(
      id: 'o1',
      title: '20% off AC service',
      subtitle: 'Book before the end of the week',
      icon: Icons.ac_unit,
      categoryId: 'ac',
    ),
    Offer(
      id: 'o2',
      title: 'Free inspection',
      subtitle: 'On your first plumbing request',
      icon: Icons.search,
      categoryId: 'plumbing',
    ),
    Offer(
      id: 'o3',
      title: 'Verified technicians',
      subtitle: 'National ID and live selfie checked',
      icon: Icons.verified_user,
    ),
  ];

  static const List<Technician> technicians = <Technician>[
    Technician(
      id: 't1',
      name: 'Mahmoud Hassan',
      categoryId: 'plumbing',
      profession: 'Plumber',
      rating: 4.9,
      reviewCount: 132,
      distanceKm: 1.2,
      inspectionFee: 100,
      isVerified: true,
      isAvailable: true,
      area: 'Nasr City, Cairo',
      completedJobs: 184,
      bio: '8+ years fixing leaks, pipe connectors, and bathroom plumbing.',
    ),
    Technician(
      id: 't2',
      name: 'Karim Adel',
      categoryId: 'electricity',
      profession: 'Electrician',
      rating: 4.8,
      reviewCount: 98,
      distanceKm: 2.0,
      inspectionFee: 120,
      isVerified: true,
      isAvailable: true,
      area: 'Heliopolis, Cairo',
      completedJobs: 141,
      bio: 'Certified household electrical troubleshooting and breaker panels.',
    ),
    Technician(
      id: 't3',
      name: 'Sayed Ibrahim',
      categoryId: 'carpentry',
      profession: 'Carpenter',
      rating: 4.7,
      reviewCount: 76,
      distanceKm: 3.4,
      inspectionFee: 90,
      isVerified: true,
      isAvailable: false,
      area: 'Maadi, Cairo',
      completedJobs: 92,
      bio: 'Door locks, wooden cabinets, hinges, and custom furniture repair.',
    ),
    Technician(
      id: 't4',
      name: 'Mostafa Nabil',
      categoryId: 'ac',
      profession: 'AC Technician',
      rating: 4.9,
      reviewCount: 154,
      distanceKm: 1.8,
      inspectionFee: 150,
      isVerified: true,
      isAvailable: true,
      area: 'Nasr City, Cairo',
      completedJobs: 210,
      bio: 'Split & central AC maintenance, gas refill, and deep cleaning.',
    ),
    Technician(
      id: 't5',
      name: 'Hany Fathy',
      categoryId: 'painting',
      profession: 'Painter',
      rating: 4.5,
      reviewCount: 41,
      distanceKm: 4.1,
      inspectionFee: 80,
      isVerified: false,
      isAvailable: true,
      area: 'Dokki, Giza',
      completedJobs: 53,
    ),
    Technician(
      id: 't6',
      name: 'Ashraf Samir',
      categoryId: 'plumbing',
      profession: 'Plumber',
      rating: 4.6,
      reviewCount: 63,
      distanceKm: 2.7,
      inspectionFee: 90,
      isVerified: true,
      isAvailable: true,
      area: 'Smouha, Alexandria',
      completedJobs: 79,
    ),
    Technician(
      id: 't7',
      name: 'Nourhan Emad',
      categoryId: 'cleaning',
      profession: 'Cleaning Specialist',
      rating: 4.8,
      reviewCount: 110,
      distanceKm: 0.9,
      inspectionFee: 70,
      isVerified: true,
      isAvailable: true,
      area: 'New Cairo',
      completedJobs: 128,
    ),
    Technician(
      id: 't8',
      name: 'Walid Gamal',
      categoryId: 'appliances',
      profession: 'Appliance Technician',
      rating: 4.4,
      reviewCount: 29,
      distanceKm: 5.3,
      inspectionFee: 110,
      isVerified: true,
      isAvailable: false,
      area: 'Sidi Gaber, Alexandria',
      completedJobs: 44,
    ),
  ];
}
