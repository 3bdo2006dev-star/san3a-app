import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/location/egypt_governorates.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/ux_states.dart';
import '../../data/models/account_models.dart';
import '../../state/account_controller.dart';

class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});

  IconData _iconFor(String label) {
    switch (label) {
      case 'Home':
        return Icons.home_outlined;
      case 'Work':
        return Icons.work_outline;
      default:
        return Icons.place_outlined;
    }
  }

  Future<void> _add(BuildContext context) async {
    final SavedAddress? address = await showModalBottomSheet<SavedAddress>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _AddAddressSheet(),
    );
    if (address == null) return;
    try {
      await AccountController.instance.addAddressRemote(
        label: address.label,
        addressLine: address.addressLine,
        area: address.area,
        city: address.city,
        lat: address.latitude,
        lng: address.longitude,
      );
    } catch (e) {
      if (context.mounted) showMessage(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AccountController controller = AccountController.instance;
    return Scaffold(
      appBar: AppBar(title: Text(AppL10n.tr('Saved Addresses'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text(AppL10n.tr('Add New Address')),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: ListenableBuilder(
              listenable: controller,
              builder: (BuildContext context, _) {
                final List<SavedAddress> addresses = controller.addresses;
                if (addresses.isEmpty) {
                  return AppEmptyWidget(
                    icon: Icons.location_off_outlined,
                    title: AppL10n.pick(
                      'No saved addresses',
                      'لا توجد عناوين محفوظة',
                    ),
                    subtitle: AppL10n.pick(
                      'Add your home or work address to book faster.',
                      'أضف عنوان منزلك أو عملك للحجز بشكل أسرع.',
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSizes.listBottomInset,
                  ),
                  itemCount: addresses.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (BuildContext context, int index) {
                    final SavedAddress a = addresses[index];
                    return Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: Icon(_iconFor(a.label)),
                        title: Text(AppL10n.tr(a.label)),
                        subtitle:
                            Text('${a.addressLine}\n${a.area}, ${a.city}'),
                        isThreeLine: true,
                        trailing: IconButton(
                          tooltip:
                              AppL10n.pick('Delete address', 'حذف العنوان'),
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            try {
                              await controller.removeAddressRemote(a.id);
                            } catch (e) {
                              if (context.mounted) {
                                showMessage(context, e.toString(),
                                    isError: true);
                              }
                            }
                          },
                        ),
                      ),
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

class _AddAddressSheet extends StatefulWidget {
  const _AddAddressSheet();

  @override
  State<_AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends State<_AddAddressSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _line = TextEditingController();
  final TextEditingController _area = TextEditingController();
  EgyptGovernorate _governorate = EgyptGovernorates.all.first;
  String _label = 'Home';

  @override
  void dispose() {
    _line.dispose();
    _area.dispose();
    super.dispose();
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty)
      ? AppL10n.tr('This field is required')
      : null;

  Future<void> _pickGovernorate() async {
    final EgyptGovernorate? picked = await EgyptGovernorates.showPicker(
      context,
      selectedName: _governorate.nameEn,
    );
    if (picked != null && mounted) {
      setState(() => _governorate = picked);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      SavedAddress(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        label: _label,
        addressLine: _line.text.trim(),
        area: _area.text.trim(),
        city: _governorate.nameEn,
        latitude: _governorate.lat,
        longitude: _governorate.lng,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                AppL10n.pick('New address', 'عنوان جديد'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              SegmentedButton<String>(
                segments: <ButtonSegment<String>>[
                  ButtonSegment<String>(
                    value: 'Home',
                    label: Text(AppL10n.pick('Home', 'المنزل')),
                  ),
                  ButtonSegment<String>(
                    value: 'Work',
                    label: Text(AppL10n.pick('Work', 'العمل')),
                  ),
                  ButtonSegment<String>(
                    value: 'Other',
                    label: Text(AppL10n.pick('Other', 'أخرى')),
                  ),
                ],
                selected: <String>{_label},
                onSelectionChanged: (Set<String> s) =>
                    setState(() => _label = s.first),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _line,
                label: AppL10n.pick('Address', 'العنوان'),
                textInputAction: TextInputAction.next,
                validator: _required,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _area,
                label: AppL10n.pick('Area / neighborhood', 'المنطقة / الحي'),
                textInputAction: TextInputAction.next,
                validator: _required,
              ),
              const SizedBox(height: AppSpacing.md),
              InkWell(
                onTap: _pickGovernorate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: AppL10n.pick('Governorate', 'المحافظة'),
                    border: const OutlineInputBorder(),
                    suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                  child: Text(_governorate.localizedName),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: AppL10n.tr('Save Address'),
                icon: Icons.save_outlined,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
