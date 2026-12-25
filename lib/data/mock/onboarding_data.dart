import 'package:material_ui/material_ui.dart';

import '../models/onboarding_item.dart';

const List<OnboardingItem> onboardingItems = <OnboardingItem>[
  OnboardingItem(
    title: 'Find craftsmen near you',
    description:
        'Plumbers, electricians, cleaners and more — matched to your area in minutes.',
    icon: Icons.location_on_rounded,
  ),
  OnboardingItem(
    title: 'Verified & rated pros',
    description:
        'Every provider passes National ID and live selfie verification, with ratings from completed jobs only.',
    icon: Icons.verified_user_rounded,
  ),
  OnboardingItem(
    title: 'AI diagnosis & clear pricing',
    description:
        'Describe the problem, get an instant preliminary estimate, and approve the final price after inspection.',
    icon: Icons.auto_awesome_rounded,
  ),
];
