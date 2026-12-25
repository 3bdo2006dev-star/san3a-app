import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/app_button.dart';
import '../../data/models/service_item.dart';
import 'widgets/detail_widgets.dart';

class ServiceDetailsScreen extends StatelessWidget {
  const ServiceDetailsScreen({super.key, required this.service});

  final HomeService service;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return DetailsPage(
      title: 'Service details',
      action: AppButton(
        label: 'Request service',
        icon: Icons.send_rounded,
        onPressed: () => Navigator.pushNamed(
          context,
          AppRoutes.createRequest,
          arguments: service,
        ),
      ),
      children: <Widget>[
        Material(
          color: theme.colorScheme.primaryContainer,
          borderRadius: AppRadius.lgAll,
          child: SizedBox(
            height: AppSizes.serviceHeroHeight,
            child: Icon(
              service.icon,
              size: AppSizes.serviceHeroIcon,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(service.name, style: theme.textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.md),
        DetailSection(
          title: 'About this service',
          children: <Widget>[Text(service.description)],
        ),
        DetailSection(
          title: 'Estimated cost',
          children: <Widget>[
            Text(
              service.estimate,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Illustrative estimate only. Final pricing is confirmed after inspection when required.',
            ),
          ],
        ),
        const DetailSection(
          title: 'How it works',
          children: <Widget>[
            DetailLine(label: '1. Describe the issue', value: 'AI + Photo'),
            DetailLine(label: '2. Technician matched', value: 'By location'),
            DetailLine(label: '3. Confirm price', value: 'After inspection'),
          ],
        ),
      ],
    );
  }
}
