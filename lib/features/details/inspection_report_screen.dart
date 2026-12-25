import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/app_button.dart';
import '../../data/models/booking.dart';
import 'widgets/detail_widgets.dart';

class InspectionReportScreen extends StatelessWidget {
  const InspectionReportScreen({super.key, required this.booking});

  final Booking booking;

  Future<void> _confirm(BuildContext context, QuoteDecision decision) async {
    final bool approve = decision == QuoteDecision.approved;
    final bool confirmed = await showConfirmDialog(
      context,
      title: approve ? 'Approve final price?' : 'Decline final price?',
      message: approve
          ? 'Confirm the quoted amount of ${booking.report!.total} EGP (demo).'
          : 'Decline the quote for this booking (demo).',
      confirmLabel: 'Confirm',
      destructive: !approve,
    );
    if (context.mounted && confirmed) {
      Navigator.pop(context, decision);
    }
  }

  @override
  Widget build(BuildContext context) {
    final InspectionReport? report = booking.report;
    if (report == null) {
      return const DetailsPage(
        title: 'Inspection report',
        children: <Widget>[
          Center(child: Text('No inspection report available.')),
        ],
      );
    }

    return DetailsPage(
      title: 'Inspection report',
      action: booking.decision != QuoteDecision.pending
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppButton(
                  label: 'Approve price',
                  icon: Icons.check_rounded,
                  onPressed: () => _confirm(context, QuoteDecision.approved),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Decline price',
                  icon: Icons.close_rounded,
                  variant: AppButtonVariant.outlined,
                  onPressed: () => _confirm(context, QuoteDecision.declined),
                ),
              ],
            ),
      children: <Widget>[
        Text(
          'Technical inspection',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text('Booking #${booking.id}'),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: Alignment.centerLeft,
          child: StatusChip(booking.status),
        ),
        const SizedBox(height: AppSpacing.lg),
        DetailSection(
          title: 'Findings',
          children: <Widget>[Text(report.findings)],
        ),
        DetailSection(
          title: 'Cost breakdown',
          children: <Widget>[
            DetailLine(label: 'Labor', value: '${report.labor} EGP'),
            DetailLine(label: 'Materials', value: '${report.materials} EGP'),
            const Divider(),
            DetailLine(label: 'Final total', value: '${report.total} EGP'),
          ],
        ),
        const Text('Simulated quotation — no payment gateway is connected.'),
      ],
    );
  }
}
