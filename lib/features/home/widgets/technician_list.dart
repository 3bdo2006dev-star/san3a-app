import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/ux_states.dart';
import '../../../data/models/technician.dart';
import 'technician_card.dart';

class TechnicianList extends StatelessWidget {
  const TechnicianList({
    super.key,
    required this.technicians,
    required this.onSelected,
  });

  final List<Technician> technicians;
  final ValueChanged<Technician> onSelected;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: technicians.length,
      itemBuilder: (BuildContext context, int index) {
        final Technician technician = technicians[index];
        return AnimatedListItem(
          index: index,
          child: Padding(
            key: ValueKey<String>(technician.id),
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: TechnicianCard(
              technician: technician,
              onTap: () => onSelected(technician),
            ),
          ),
        );
      },
    );
  }
}
