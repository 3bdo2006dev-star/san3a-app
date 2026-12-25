import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/location/egypt_governorates.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/external_url.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/chat_models.dart';
import '../../data/repositories/provider_repository.dart';
import '../../state/chat_controller.dart';

/// Route: AppRoutes.activeJob ('/provider/active-job') — matches Frame-18.png.
class ActiveJobScreen extends StatefulWidget {
  const ActiveJobScreen({super.key, this.jobData});

  final Map<String, dynamic>? jobData;

  @override
  State<ActiveJobScreen> createState() => _ActiveJobScreenState();
}

class _ActiveJobScreenState extends State<ActiveJobScreen> {
  bool _updatingStatus = false;
  late int? _boId = (widget.jobData?['bo_id'] as num?)?.toInt();
  late final int? _seqId = (widget.jobData?['seq_id'] as num?)?.toInt();
  late String _status = ((widget.jobData?['bo_status'] ??
              widget.jobData?['seq_status'] ??
              'accepted')
          .toString())
      .toLowerCase();

  String get _clientName {
    final String f = (widget.jobData?['u_f_name'] as String? ?? '').trim();
    final String rawL = (widget.jobData?['u_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String full = '$f $l'.trim();
    return full.isNotEmpty ? full : 'Youssef Mahmoud';
  }

  bool get _isPending => _status == 'pending' || _status == 'open';
  bool get _isCompleted => _status == 'completed';

  String get _statusLabel {
    switch (_status) {
      case 'pending':
      case 'open':
        return AppL10n.tr('Pending');
      case 'completed':
        return AppL10n.tr('Completed');
      case 'in_progress':
      case 'en_route':
      case 'arrived':
        return AppL10n.tr('In Progress');
      default:
        return AppL10n.tr('Accepted');
    }
  }

  Future<void> _openChat(BuildContext context) async {
    if (_boId != null) {
      try {
        final ChatThread thread =
            await ChatController.instance.openBookingThread(
          boId: _boId!,
          peerName: _clientName,
          profession: (widget.jobData?['se_name'] as String?) ?? 'Client',
        );
        if (!context.mounted) return;
        Navigator.of(context).pushNamed(
          AppRoutes.chatRoom,
          arguments: <String, Object?>{'thread': thread, 'isProvider': true},
        );
        return;
      } catch (e) {
        if (context.mounted) showMessage(context, e.toString(), isError: true);
        return;
      }
    }
    final ChatThread thread = ChatController.instance.openOrCreateThread(
      technicianId: 'c_youssef',
      technicianName: _clientName,
      profession: 'Client',
    );
    Navigator.of(context).pushNamed(
      AppRoutes.chatRoom,
      arguments: <String, Object?>{'thread': thread, 'isProvider': true},
    );
  }

  Future<void> _acceptRequest() async {
    if (_updatingStatus) return;
    setState(() => _updatingStatus = true);
    try {
      if (_boId != null) {
        await ApiProviderRepository.instance
            .updateBookingStatus(_boId!, status: 'accepted');
      } else if (_seqId != null) {
        final Map<String, dynamic> res =
            await ApiProviderRepository.instance.acceptRequest(_seqId);
        final dynamic booking = res['booking'];
        if (booking is Map && booking['bo_id'] != null) {
          _boId = (booking['bo_id'] as num?)?.toInt();
        }
      }
      if (!mounted) return;
      setState(() => _status = 'accepted');
      showMessage(
        context,
        AppL10n.pick('Request accepted!', 'تم قبول الطلب!'),
      );
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  Future<void> _declineRequest() async {
    if (_updatingStatus) return;
    setState(() => _updatingStatus = true);
    try {
      if (_seqId != null && _boId == null) {
        await ApiProviderRepository.instance.declineRequest(_seqId);
      } else if (_boId != null) {
        await ApiProviderRepository.instance
            .updateBookingStatus(_boId!, status: 'cancelled');
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  Future<void> _markCompleted() async {
    if (_updatingStatus) return;
    setState(() => _updatingStatus = true);
    try {
      if (_boId != null) {
        await ApiProviderRepository.instance
            .updateBookingStatus(_boId!, status: 'completed');
      }
      if (!mounted) return;
      setState(() => _status = 'completed');
      showMessage(
        context,
        AppL10n.pick(
          'Job marked as completed!',
          'تم تحديد الطلب كمكتمل!',
        ),
      );
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  _SharedChatLocation? _findSharedLocation(List<ChatThread> threads) {
    for (final ChatThread t in threads) {
      if (_boId != null && t.boId != _boId) continue;
      for (final ChatMessage m in t.messages.reversed) {
        final _SharedChatLocation? parsed =
            _SharedChatLocation.tryParse(m.text);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final String clientName = _clientName;
    final String initial =
        clientName.isNotEmpty ? clientName[0].toUpperCase() : 'C';
    final String rawCity = (widget.jobData?['ad_city'] as String?) ?? '';
    final String rawArea = (widget.jobData?['ad_area'] as String?) ??
        (widget.jobData?['ad_address_line'] as String?) ??
        '';
    final String governorate = rawCity.isNotEmpty
        ? EgyptGovernorates.findByName(rawCity).localizedName
        : (rawArea.isNotEmpty
            ? EgyptGovernorates.findByName(rawArea).localizedName
            : AppL10n.pick('Cairo', 'القاهرة'));
    final String area = rawArea.isNotEmpty && rawArea != rawCity
        ? '$rawArea, $governorate'
        : governorate;
    final String desc = (widget.jobData?['seq_description'] as String?) ??
        (widget.jobData?['se_name'] as String?) ??
        'Service visit';
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 16, 10),
                child: Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.tr('Active Job'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A4934),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const CircleAvatar(
                            radius: 4,
                            backgroundColor: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _statusLabel,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: const Color(0xFF073123),
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                clientName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppL10n.pick(
                                  '★ 4.8 (Client Rating)',
                                  '★ 4.8 (تقييم العميل)',
                                ),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF06291D),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.primary),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  AppL10n.pick(
                                      'Agreed Price', 'السعر المتفق عليه'),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  AppL10n.egpAmount(250),
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.emeraldCard,
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: AppColors.emeraldBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  AppL10n.pick('Payment Method', 'طريقة الدفع'),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  AppL10n.pick('Cash', 'نقداً'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      AppL10n.tr('Problem Description'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldCard,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '"$desc"',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton.icon(
                              onPressed: () => _openChat(context),
                              icon: const Icon(
                                Icons.chat_bubble_rounded,
                                size: 18,
                              ),
                              label: Text(
                                  AppL10n.pick('Open Chat', 'فتح المحادثة')),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.declineNavy,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      AppL10n.pick('Client Location', 'موقع العميل'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF06291D),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.emeraldBorder),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SizedBox(
                            height: 104,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _ClientMapPreviewPainter(),
                              child: const Center(
                                child: Icon(
                                  Icons.location_on_rounded,
                                  color: Color(0xFFEF4444),
                                  size: 38,
                                ),
                              ),
                            ),
                          ),
                          ListenableBuilder(
                            listenable: ChatController.instance,
                            builder: (BuildContext context, _) {
                              final _SharedChatLocation? sharedLoc =
                                  _findSharedLocation(
                                ChatController.instance.threads,
                              );
                              return Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      area,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    if (sharedLoc != null) ...<Widget>[
                                      Text(
                                        sharedLoc.address,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.78),
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton.icon(
                                          onPressed: () async {
                                            final String url =
                                                'https://www.google.com/maps/search/?api=1&query=${sharedLoc.lat},${sharedLoc.lng}';
                                            final bool opened =
                                                await openExternalUrl(url);
                                            if (!opened && context.mounted) {
                                              showMessage(
                                                context,
                                                AppL10n.pick(
                                                  'Location link copied to clipboard',
                                                  'تم نسخ رابط الموقع',
                                                ),
                                              );
                                            }
                                          },
                                          icon: const Icon(
                                            Icons.map_rounded,
                                            size: 17,
                                            color: AppColors.primary,
                                          ),
                                          label: Text(
                                            AppL10n.pick(
                                              'Open Shared Location in Maps',
                                              'فتح الموقع المشارك في الخريطة',
                                            ),
                                            style: const TextStyle(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            side: const BorderSide(
                                              color: AppColors.primary,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ] else
                                      InkWell(
                                        onTap: () => _openChat(context),
                                        child: Row(
                                          children: <Widget>[
                                            Icon(
                                              Icons.chat_bubble_outline_rounded,
                                              size: 15,
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.9),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                AppL10n.pick(
                                                  'Ask client for exact pin in chat',
                                                  'اطلب من العميل إرسال موقعه الدقيق في المحادثة',
                                                ),
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.72),
                                                  fontSize: 12.5,
                                                  decoration:
                                                      TextDecoration.underline,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                color: const Color(0xFF06281D),
                child: _isPending
                    ? Row(
                        children: <Widget>[
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: OutlinedButton(
                                onPressed:
                                    _updatingStatus ? null : _declineRequest,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFEF4444),
                                  side: const BorderSide(
                                    color: Color(0xFFEF4444),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: Text(
                                  AppL10n.tr('Decline'),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed:
                                    _updatingStatus ? null : _acceptRequest,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: const Color(0xFF052E20),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: _updatingStatus
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Color(0xFF052E20),
                                        ),
                                      )
                                    : Text(
                                        AppL10n.pick(
                                          'Accept Request',
                                          'قبول الطلب',
                                        ),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isCompleted || _updatingStatus
                              ? null
                              : _markCompleted,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isCompleted
                                ? const Color(0xFF0E4A36)
                                : AppColors.primary,
                            foregroundColor: _isCompleted
                                ? AppColors.primary
                                : const Color(0xFF052E20),
                            disabledBackgroundColor: const Color(0xFF0E4A36),
                            disabledForegroundColor: AppColors.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _updatingStatus
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Color(0xFF052E20),
                                  ),
                                )
                              : Text(
                                  _isCompleted
                                      ? AppL10n.pick(
                                          'Job Completed',
                                          'تم إكمال الطلب',
                                        )
                                      : AppL10n.pick(
                                          'Mark Job as Completed',
                                          'تحديد الطلب كمكتمل',
                                        ),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClientMapPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0A4330),
    );
    final Paint route = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 4;
    canvas.drawLine(
      Offset(0, size.height * 0.6),
      Offset(size.width * 0.4, size.height * 0.25),
      route,
    );
    canvas.drawLine(
      Offset(size.width * 0.4, size.height * 0.25),
      Offset(size.width * 0.65, size.height * 0.8),
      route,
    );
    canvas.drawLine(
      Offset(size.width * 0.65, size.height * 0.8),
      Offset(size.width, 0),
      route,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SharedChatLocation {
  const _SharedChatLocation({
    required this.lat,
    required this.lng,
    required this.address,
  });

  final double lat;
  final double lng;
  final String address;

  static _SharedChatLocation? tryParse(String text) {
    if (!text.startsWith('[SAN3A_LOC]|')) return null;
    final List<String> parts = text.split('|');
    if (parts.length < 4) return null;
    final double? lat = double.tryParse(parts[1]);
    final double? lng = double.tryParse(parts[2]);
    if (lat == null || lng == null) return null;
    final String addr = parts.sublist(3).join('|').trim();
    return _SharedChatLocation(
      lat: lat,
      lng: lng,
      address: addr.isNotEmpty ? addr : '$lat, $lng',
    );
  }
}
