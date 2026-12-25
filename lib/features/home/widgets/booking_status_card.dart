import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/booking.dart';

class BookingStatusCard extends StatelessWidget {
  const BookingStatusCard({
    super.key,
    required this.booking,
    required this.onTap,
  });

  final HomeBookingSummary booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Card(
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(booking.service, style: text.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${booking.status} • ${booking.technicianName}',
                style: text.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              LinearProgressIndicator(
                value: booking.progress,
                borderRadius: AppRadius.mdAll,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
