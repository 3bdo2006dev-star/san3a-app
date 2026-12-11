import '../models/account_models.dart';

abstract final class MockAccountData {
  static const UserProfile profile = UserProfile(
    firstName: 'Ahmed',
    lastName: 'Mohamed',
    phone: '01012345678',
    email: 'customer@san3a.app',
  );

  /// Aligned with MockHomeData technician IDs (t1, t2, t4).
  static const List<SavedProvider> savedProviders = <SavedProvider>[
    SavedProvider(
      id: 't1',
      name: 'Mahmoud Hassan',
      specialty: 'Plumber',
      area: 'Nasr City, Cairo',
      rating: 4.9,
      completedJobs: 184,
    ),
    SavedProvider(
      id: 't2',
      name: 'Karim Adel',
      specialty: 'Electrician',
      area: 'Heliopolis, Cairo',
      rating: 4.8,
      completedJobs: 141,
    ),
    SavedProvider(
      id: 't4',
      name: 'Mostafa Nabil',
      specialty: 'AC Technician',
      area: 'Nasr City, Cairo',
      rating: 4.9,
      completedJobs: 210,
    ),
  ];

  static const List<SavedAddress> addresses = <SavedAddress>[
    SavedAddress(
      id: 'a1',
      label: 'Home',
      addressLine: '12 El Tayaran Street, Building 4, Floor 2',
      area: 'Nasr City',
      city: 'Cairo',
    ),
    SavedAddress(
      id: 'a2',
      label: 'Work',
      addressLine: '5 University Road, Smouha',
      area: 'Sidi Gaber',
      city: 'Alexandria',
    ),
  ];
}
