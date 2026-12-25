import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/provider_repository.dart';

/// Requests tab in ProviderShell — matches Frame-27.png (Pending) and Frame-34.png (History).
class ProviderRequestsScreen extends StatefulWidget {
  const ProviderRequestsScreen({super.key});

  @override
  State<ProviderRequestsScreen> createState() => _ProviderRequestsScreenState();
}

class _ProviderRequestsScreenState extends State<ProviderRequestsScreen> {
  bool _showHistory = false;
  bool _loading = true;
  List<Map<String, dynamic>> _pending = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _history = <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final List<List<Map<String, dynamic>>> res =
          await Future.wait<List<Map<String, dynamic>>>(
        <Future<List<Map<String, dynamic>>>>[
          ApiProviderRepository.instance.getRequests(tab: 'pending'),
          ApiProviderRepository.instance.getRequests(tab: 'completed'),
        ],
      );
      if (!mounted) return;
      setState(() {
        _pending = res[0];
        _history = res[1];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _clientName(Map<String, dynamic> row) {
    final String f = (row['u_f_name'] as String? ?? '').trim();
    final String rawL = (row['u_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String full = '$f $l'.trim();
    return full.isNotEmpty ? full : 'Client';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Center(
                  child: Text(
                    _showHistory
                        ? AppL10n.pick('Service History', 'سجل الخدمات')
                        : AppL10n.pick('My Requests', 'طلباتي'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: <Widget>[
                    _ReqTab(
                      label: AppL10n.pick(
                        'Pending (${_pending.length})',
                        'قيد الانتظار (${_pending.length})',
                      ),
                      active: !_showHistory,
                      onTap: () => setState(() => _showHistory = false),
                    ),
                    const SizedBox(width: 12),
                    _ReqTab(
                      label: AppL10n.pick(
                        'History (${_history.length})',
                        'السجل (${_history.length})',
                      ),
                      active: _showHistory,
                      onTap: () => setState(() => _showHistory = true),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _showHistory ? _buildHistory() : _buildPending(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPending() {
    if (_pending.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          SizedBox(
            height: 240,
            child: Center(
              child: Text(
                AppL10n.pick('No pending requests.', 'لا توجد طلبات معلقة.'),
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      itemCount: _pending.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (BuildContext context, int i) {
        final Map<String, dynamic> r = _pending[i];
        final String title = (r['se_name'] as String?) ?? 'Service';
        final String area =
            (r['ad_area'] as String?) ?? (r['ad_city'] as String?) ?? 'Nearby';
        final String budget = r['seq_budget_min'] != null
            ? '${r['seq_budget_min']} EGP'
            : 'Open Budget';
        final String desc =
            (r['seq_description'] as String?) ?? 'Service request';
        return _PendingReqCard(
          title: title,
          subtitle: '$area • $budget',
          quote: '"$desc"',
          timeAgo: (r['seq_scheduled_date'] as String?) ?? 'Today',
          onViewDetails: () => Navigator.of(context).pushNamed(
            AppRoutes.reviewRequest,
            arguments: r,
          ),
        );
      },
    );
  }

  Widget _buildHistory() {
    if (_history.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          SizedBox(
            height: 240,
            child: Center(
              child: Text(
                AppL10n.pick(
                    'No completed jobs yet.', 'لا توجد أعمال مكتملة بعد.'),
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      itemCount: _history.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (BuildContext context, int i) {
        final Map<String, dynamic> b = _history[i];
        final int? boId = (b['bo_id'] as num?)?.toInt();
        final String title = (b['se_name'] as String?) ?? 'Service';
        final String client = _clientName(b);
        return _HistoryCard(
          title: title,
          price: AppL10n.pick('Completed', 'مكتمل'),
          craftsman: '${AppL10n.pick('Client', 'العميل')}: $client',
          date: (b['ad_area'] as String?) ??
              (b['ad_city'] as String?) ??
              'Completed Successfully',
          onInvoice: () => Navigator.of(context).pushNamed(
            AppRoutes.invoiceSummary,
            arguments: <String, Object?>{
              if (boId != null) 'boId': boId,
              'client': client,
              'service': title,
              'showBackToHome': false,
            },
          ),
        );
      },
    );
  }
}

class _ReqTab extends StatelessWidget {
  const _ReqTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.primary),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF052E20) : AppColors.primary,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _PendingReqCard extends StatelessWidget {
  const _PendingReqCard({
    required this.title,
    required this.subtitle,
    required this.quote,
    required this.timeAgo,
    required this.onViewDetails,
  });

  final String title;
  final String subtitle;
  final String quote;
  final String timeAgo;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.emeraldCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.emeraldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const CircleAvatar(
                radius: 19,
                backgroundColor: Color(0xFF06251B),
                child: Icon(
                  Icons.bolt_rounded,
                  color: Color(0xFFFACC15),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF423A1A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  AppL10n.tr('Pending'),
                  style: const TextStyle(
                    color: Color(0xFFFACC15),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            quote,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withValues(alpha: 0.12), height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                timeAgo,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 12.5,
                ),
              ),
              GestureDetector(
                onTap: onViewDetails,
                child: const Text(
                  'View Details >',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.title,
    required this.price,
    required this.craftsman,
    required this.date,
    required this.onInvoice,
  });

  final String title;
  final String price;
  final String craftsman;
  final String date;
  final VoidCallback onInvoice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.emeraldCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.emeraldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                price,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            craftsman,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            date,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 12),
          Divider(color: Colors.white.withValues(alpha: 0.12), height: 1),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: GestureDetector(
              onTap: onInvoice,
              child: const Text(
                'Invoice >',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
