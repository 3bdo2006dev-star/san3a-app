import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/ux_states.dart';
import '../../data/models/account_models.dart';
import '../../data/models/technician.dart';
import '../../data/repositories/home_repository.dart';
import '../../state/account_controller.dart';
import 'widgets/saved_provider_card.dart';

class SavedProvidersScreen extends StatelessWidget {
  const SavedProvidersScreen({super.key, required this.homeRepository});

  final HomeRepository homeRepository;

  void _open(BuildContext context, SavedProvider provider) {
    final Technician? found = homeRepository.findTechnicianById(provider.id);
    final Technician tech = found ??
        Technician(
          id: provider.id,
          name: provider.name,
          categoryId: 'plumbing',
          profession: provider.specialty,
          rating: provider.rating,
          reviewCount: provider.completedJobs,
          distanceKm: 2.0,
          inspectionFee: 100,
          isVerified: true,
          isAvailable: provider.isAvailable,
          area: provider.area,
          completedJobs: provider.completedJobs,
        );
    Navigator.of(context).pushNamed(
      AppRoutes.technicianDetails,
      arguments: tech,
    );
  }

  Future<void> _remove(BuildContext context, SavedProvider provider) async {
    final AccountController controller = AccountController.instance;
    try {
      await controller.toggleSavedRemote(provider, prsId: provider.prsId);
      if (!context.mounted) return;
      showMessage(
        context,
        '${provider.name} removed from saved',
      );
    } catch (e) {
      if (context.mounted) showMessage(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AccountController controller = AccountController.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Saved providers')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: ListenableBuilder(
              listenable: controller,
              builder: (BuildContext context, _) {
                final List<SavedProvider> providers = controller.savedProviders;
                if (providers.isEmpty) {
                  return const AppEmptyWidget(
                    icon: Icons.favorite_border,
                    title: 'No saved providers yet',
                    subtitle:
                        'Tap the heart on a technician you like and they will show up here for quick booking.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: providers.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (BuildContext context, int index) {
                    final SavedProvider provider = providers[index];
                    return SavedProviderCard(
                      provider: provider,
                      onTap: () => _open(context, provider),
                      onRemove: () => _remove(context, provider),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
