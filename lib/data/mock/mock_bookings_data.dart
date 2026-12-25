import 'package:material_ui/material_ui.dart';

import '../models/booking.dart';
import '../models/service_item.dart';

abstract final class MockBookingsData {
  static const List<HomeService> services = <HomeService>[
    HomeService(
      id: 'plumbing',
      categoryId: 'plumbing',
      name: 'Plumbing',
      description:
          'Leak detection, tap repairs, and drainage maintenance. A technician can inspect the issue before confirming the final price.',
      icon: Icons.plumbing,
      minPrice: 200,
      maxPrice: 450,
    ),
    HomeService(
      id: 'electricity',
      categoryId: 'electricity',
      name: 'Electrical repair',
      description:
          'Inspection and repair of household electrical faults, sockets, and lighting.',
      icon: Icons.electrical_services,
      minPrice: 250,
      maxPrice: 500,
    ),
    HomeService(
      id: 'carpentry',
      categoryId: 'carpentry',
      name: 'Carpentry',
      description:
          'Repair of doors, cabinets, hinges, and other wooden fixtures.',
      icon: Icons.carpenter,
      minPrice: 180,
      maxPrice: 400,
    ),
    HomeService(
      id: 'ac',
      categoryId: 'ac',
      name: 'AC Repair & Cleaning',
      description:
          'Filter deep-clean, coolant check, and compressor diagnostics.',
      icon: Icons.ac_unit,
      minPrice: 300,
      maxPrice: 650,
    ),
    HomeService(
      id: 'painting',
      categoryId: 'painting',
      name: 'Painting',
      description: 'Wall patching, primer coats, and interior room painting.',
      icon: Icons.format_paint,
      minPrice: 350,
      maxPrice: 900,
    ),
    HomeService(
      id: 'cleaning',
      categoryId: 'cleaning',
      name: 'Home Cleaning',
      description: 'Deep kitchen, bathroom, and apartment sanitization.',
      icon: Icons.cleaning_services,
      minPrice: 250,
      maxPrice: 550,
    ),
    HomeService(
      id: 'appliances',
      categoryId: 'appliances',
      name: 'Appliances',
      description: 'Washer, fridge, and oven troubleshooting and repair.',
      icon: Icons.kitchen,
      minPrice: 220,
      maxPrice: 600,
    ),
    HomeService(
      id: 'gardening',
      categoryId: 'gardening',
      name: 'Gardening',
      description: 'Lawn trimming, plant care, and balcony landscaping.',
      icon: Icons.yard,
      minPrice: 150,
      maxPrice: 380,
    ),
  ];

  static final List<Booking> initialBookings = <Booking>[
    Booking(
      id: 'SN-1024',
      service: services[0],
      address: '12 El Tayaran St, Nasr City, Cairo',
      schedule: '05 Dec 2026, 10:00 AM',
      description: 'Water leaking from the kitchen sink pipe.',
      provider: 'Mahmoud Hassan',
      needsInspection: true,
      report: const InspectionReport(
        findings:
            'A damaged under-sink pipe connector needs replacement. Technician will pressure-test after repair.',
        labor: 220,
        materials: 100,
      ),
    ),
    Booking(
      id: 'SN-1025',
      service: services[1],
      address: '5 University Road, Sidi Gaber, Alexandria',
      schedule: '06 Dec 2026, 12:00 PM',
      description: 'Living room power socket is sparking when plugged in.',
      provider: 'Karim Adel',
    ),
    Booking(
      id: 'SN-1021',
      service: services[3],
      address: '12 El Tayaran St, Nasr City, Cairo',
      schedule: '01 Dec 2026, 03:00 PM',
      description: 'Bedroom AC cooling efficiency dropped.',
      provider: 'Mostafa Nabil',
      report: const InspectionReport(
        findings: 'Filter cleaning and R410A refrigerant top-up completed.',
        labor: 250,
        materials: 200,
      ),
      decision: QuoteDecision.approved,
      isCompleted: true,
      userRating: 5,
    ),
  ];
}
