import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/state_view.dart';
import '../../core/widgets/ux_states.dart';
import '../../data/models/service_category.dart';
import '../../data/models/technician.dart';
import '../../data/repositories/home_repository.dart';
import '../../state/technician_search_controller.dart';
import '../home/widgets/technician_card.dart';

/// Full search for technicians by name, profession or service.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.repository});

  final HomeRepository repository;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TechnicianSearchController _controller =
      TechnicianSearchController(widget.repository);
  final TextEditingController _field = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _field.dispose();
    super.dispose();
  }

  void _clear() {
    _field.clear();
    _controller.clear();
  }

  void _openTechnician(Technician technician) {
    FocusScope.of(context).unfocus();
    Navigator.pushNamed(
      context,
      AppRoutes.technicianDetails,
      arguments: technician,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: ListenableBuilder(
              listenable: _controller,
              builder: (BuildContext context, _) =>
                  switch (_controller.status) {
                SearchStatus.loading => const AppLoadingWidget(
                    message: 'Loading technicians...',
                  ),
                SearchStatus.error => StateView(
                    icon: Icons.cloud_off,
                    title: 'Something went wrong',
                    message: 'We could not load the search data.',
                    actionLabel: 'Try again',
                    onAction: _controller.load,
                  ),
                SearchStatus.ready => _buildSearch(),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: TextField(
            controller: _field,
            autofocus: true,
            onChanged: _controller.setQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search by name, profession or service',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _field,
                builder: (BuildContext context, TextEditingValue value, _) =>
                    value.text.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: _clear,
                          ),
              ),
            ),
          ),
        ),
        _CategoryChips(
          categories: _controller.categories,
          selectedId: _controller.categoryId,
          onSelected: _controller.toggleCategory,
        ),
        Expanded(child: _buildResults()),
      ],
    );
  }

  Widget _buildResults() {
    if (!_controller.hasCriteria) {
      return const StateView(
        icon: Icons.search,
        title: 'Find a technician',
        message: 'Type a name or a service, or pick a service above.',
      );
    }

    final List<Technician> results = _controller.results;
    if (results.isEmpty) {
      return StateView(
        icon: Icons.search_off,
        title: 'No results found',
        message: 'Try another name or service.',
        actionLabel: 'Clear search',
        onAction: _clear,
      );
    }

    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      itemCount: results.length + 1,
      itemBuilder: (BuildContext context, int index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              results.length == 1 ? '1 result' : '${results.length} results',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          );
        }
        final Technician technician = results[index - 1];
        return Padding(
          key: ValueKey<String>(technician.id),
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: TechnicianCard(
            technician: technician,
            onTap: () => _openTechnician(technician),
          ),
        );
      },
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  final List<ServiceCategory> categories;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.textScalerOf(context).scale(AppSizes.iconLg) +
          AppSpacing.lg,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (BuildContext context, int index) {
          final ServiceCategory category = categories[index];
          return Center(
            child: ChoiceChip(
              avatar: Icon(category.icon, size: AppSizes.iconSm),
              label: Text(category.name),
              selected: category.id == selectedId,
              onSelected: (_) => onSelected(category.id),
            ),
          );
        },
      ),
    );
  }
}
