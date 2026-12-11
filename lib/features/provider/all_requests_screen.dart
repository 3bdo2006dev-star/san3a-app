import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/chat_models.dart';
import '../../data/repositories/provider_repository.dart';
import '../../state/chat_controller.dart';

/// Route: AppRoutes.allRequests ('/provider/all-requests')
/// Matches Frame-14.png (Pending), Frame-15.png (Accepted), Frame-16.png (Completed).
class AllRequestsScreen extends StatefulWidget {
  const AllRequestsScreen({super.key});

  @override
  State<AllRequestsScreen> createState() => _AllRequestsScreenState();
}

class _AllRequestsScreenState extends State<AllRequestsScreen> {
  int _tab = 0; // 0 = Pending, 1 = Accepted, 2 = Completed
  bool _loading = true;
  List<Map<String, dynamic>> _pending = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _accepted = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _completed = <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final List<List<Map<String, dynamic>>> results =
          await Future.wait<List<Map<String, dynamic>>>(
        <Future<List<Map<String, dynamic>>>>[
          ApiProviderRepository.instance.getRequests(tab: 'pending'),
          ApiProviderRepository.instance.getRequests(tab: 'accepted'),
          ApiProviderRepository.instance.getRequests(tab: 'completed'),
        ],
      );
      if (!mounted) return;
      setState(() {
        _pending = results[0];
        _accepted = results[1];
        _completed = results[2];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMessage(context, e.toString(), isError: true);
    }
  }

  Future<void> _accept(Map<String, dynamic> req) async {
    final int? seqId = (req['seq_id'] as num?)?.toInt();
    if (seqId == null) return;
    try {
      final Map<String, dynamic> res =
          await ApiProviderRepository.instance.acceptRequest(seqId);
      if (!mounted) return;
      final Map<String, dynamic>? booking = res['booking'] is Map
          ? Map<String, dynamic>.from(res['booking'] as Map)
          : null;
      final Map<String, dynamic> merged = <String, dynamic>{
        ...req,
        if (booking != null) ...booking,
      };
      await _loadAll();
      if (!mounted) return;
      Navigator.of(context).pushNamed(AppRoutes.activeJob, arguments: merged);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), isError: true);
    }
  }

  Future<void> _decline(Map<String, dynamic> req) async {
    final int? seqId = (req['seq_id'] as num?)?.toInt();
    if (seqId == null) return;
    try {
      await ApiProviderRepository.instance.declineRequest(seqId);
      if (!mounted) return;
      setState(() {
        _pending.removeWhere(
          (Map<String, dynamic> r) => (r['seq_id'] as num?)?.toInt() == seqId,
        );
      });
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), isError: true);
    }
  }

  Future<void> _openChatForJob(Map<String, dynamic> job) async {
    final int? boId = (job['bo_id'] as num?)?.toInt();
    final String name = _clientName(job);
    if (boId == null) return;
    try {
      final ChatThread t = await ChatController.instance.openBookingThread(
        boId: boId,
        peerName: name,
        profession: (job['se_name'] as String?) ?? 'Client',
      );
      if (!mounted) return;
      Navigator.of(context).pushNamed(
        AppRoutes.chatRoom,
        arguments: <String, Object?>{'thread': t, 'isProvider': true},
      );
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), isError: true);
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
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 16, 12),
                child: Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.tr('All Requests'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: <Widget>[
                    _AllReqTab(
                      label: AppL10n.pick(
                        'Pending (${_pending.length})',
                        'قيد الانتظار (${_pending.length})',
                      ),
                      active: _tab == 0,
                      onTap: () => setState(() => _tab = 0),
                    ),
                    const SizedBox(width: 8),
                    _AllReqTab(
                      label: AppL10n.pick(
                        'Accepted (${_accepted.length})',
                        'مقبول (${_accepted.length})',
                      ),
                      active: _tab == 1,
                      onTap: () => setState(() => _tab = 1),
                    ),
                    const SizedBox(width: 8),
                    _AllReqTab(
                      label: AppL10n.pick(
                        'Completed (${_completed.length})',
                        'مكتمل (${_completed.length})',
                      ),
                      active: _tab == 2,
                      onTap: () => setState(() => _tab = 2),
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
                        onRefresh: _loadAll,
                        child: _buildList(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList() {
    final List<Map<String, dynamic>> current = switch (_tab) {
      0 => _pending,
      1 => _accepted,
      _ => _completed,
    };

    if (current.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          SizedBox(
            height: 260,
            child: Center(
              child: Text(
                AppL10n.pick('No requests in this tab.', 'لا توجد طلبات هنا.'),
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      itemCount: current.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (BuildContext context, int i) {
        final Map<String, dynamic> item = current[i];
        final String client = _clientName(item);
        final String initial =
            client.isNotEmpty ? client[0].toUpperCase() : 'C';
        final String area = (item['ad_area'] as String?) ??
            (item['ad_city'] as String?) ??
            'Local area';
        final String desc = (item['seq_description'] as String?) ??
            (item['se_name'] as String?) ??
            'Service request';

        if (_tab == 0) {
          return _PendingCard(
            initial: initial,
            name: client,
            location: area,
            quote: '"$desc"',
            onTap: () => Navigator.of(context).pushNamed(
              AppRoutes.reviewRequest,
              arguments: item,
            ),
            onDecline: () => _decline(item),
            onAccept: () => _accept(item),
          );
        }

        if (_tab == 1) {
          final int? boId = (item['bo_id'] as num?)?.toInt();
          final String status = (item['bo_status'] as String?) ?? 'accepted';
          return _AcceptedCard(
            initial: initial,
            name: client,
            location: area,
            quote: '"$desc"',
            status: status,
            onCall: () => Navigator.of(context).pushNamed(
              AppRoutes.voiceCall,
              arguments: <String, Object?>{
                'name': client,
                'isProvider': true,
                if (boId != null) 'boId': boId,
              },
            ),
            onChat: () => _openChatForJob(item),
            onOpen: () => Navigator.of(context).pushNamed(
              AppRoutes.activeJob,
              arguments: item,
            ),
          );
        }

        final int? boId = (item['bo_id'] as num?)?.toInt();
        final String seName = (item['se_name'] as String?) ?? 'Service';
        return _CompletedJobCard(
          initial: initial,
          name: client,
          meta: '$seName • $area',
          onReceipt: () => Navigator.of(context).pushNamed(
            AppRoutes.invoiceSummary,
            arguments: <String, Object?>{
              if (boId != null) 'boId': boId,
              'client': client,
              'service': seName,
              'showBackToHome': false,
            },
          ),
        );
      },
    );
  }
}

class _AllReqTab extends StatelessWidget {
  const _AllReqTab({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF052E20) : AppColors.primary,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({
    required this.initial,
    required this.name,
    required this.location,
    required this.quote,
    required this.onTap,
    required this.onDecline,
    required this.onAccept,
  });

  final String initial;
  final String name;
  final String location;
  final String quote;
  final VoidCallback onTap;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF06291D),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.emeraldBorder),
        ),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF0F4C37),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        location,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0B4230),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                quote,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      onPressed: onDecline,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.declineNavy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(AppL10n.tr('Decline')),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      onPressed: onAccept,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: const Color(0xFF052E20),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        AppL10n.tr('Accept'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AcceptedCard extends StatelessWidget {
  const _AcceptedCard({
    required this.initial,
    required this.name,
    required this.location,
    required this.quote,
    required this.status,
    required this.onCall,
    required this.onChat,
    required this.onOpen,
  });

  final String initial;
  final String name;
  final String location;
  final String quote;
  final String status;
  final VoidCallback onCall;
  final VoidCallback onChat;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF06291D),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF3B82F6), width: 1.5),
        ),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF0F4C37),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        location,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A8A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0B4230),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                quote,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: ElevatedButton.icon(
                      onPressed: onChat,
                      icon: const Icon(Icons.chat_bubble_rounded, size: 17),
                      label: Text(AppL10n.tr('Chat')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.declineNavy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: ElevatedButton.icon(
                      onPressed: onCall,
                      icon: const Icon(Icons.phone_rounded, size: 17),
                      label: Text(AppL10n.tr('Call')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.declineNavy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      onPressed: onOpen,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: const Color(0xFF052E20),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        AppL10n.pick('Manage', 'إدارة'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletedJobCard extends StatelessWidget {
  const _CompletedJobCard({
    required this.initial,
    required this.name,
    required this.meta,
    required this.onReceipt,
  });

  final String initial;
  final String name;
  final String meta;
  final VoidCallback onReceipt;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF06291D),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.emeraldBorder),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFF0F4C37),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      meta,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: onReceipt,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(
                  Icons.description_rounded,
                  color: Colors.white70,
                  size: 17,
                ),
                const SizedBox(width: 6),
                Text(
                  AppL10n.pick('View Receipt', 'عرض الفاتورة'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
