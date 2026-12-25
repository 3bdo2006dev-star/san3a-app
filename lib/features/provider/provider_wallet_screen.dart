import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/provider_repository.dart';

/// Wallet tab in ProviderShell — matches Frame-28.png ("My Wallet").
class ProviderWalletScreen extends StatefulWidget {
  const ProviderWalletScreen({super.key});

  @override
  State<ProviderWalletScreen> createState() => _ProviderWalletScreenState();
}

class _ProviderWalletScreenState extends State<ProviderWalletScreen> {
  bool _loading = true;
  double _totalBalance = 0;
  List<Map<String, dynamic>> _transactions = <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final Map<String, dynamic> data =
          await ApiProviderRepository.instance.getWallet();
      if (!mounted) return;
      final List<dynamic> rawTx =
          data['transactions'] as List<dynamic>? ?? <dynamic>[];
      setState(() {
        _totalBalance =
            double.tryParse((data['total_balance'] ?? '0').toString()) ?? 0;
        _transactions = rawTx
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
              children: <Widget>[
                Center(
                  child: Text(
                    AppL10n.pick('My Wallet', 'محفظتي'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.emeraldBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        AppL10n.pick('Total Balance', 'إجمالي الرصيد'),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: <Widget>[
                          Text(
                            _totalBalance.toStringAsFixed(0),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            AppL10n.pick('EGP', 'ج.م'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  AppL10n.tr('Recent Transactions'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  )
                else if (_transactions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        AppL10n.pick(
                          'No completed payments yet.',
                          'لا توجد معاملات مالية بعد.',
                        ),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  )
                else
                  ..._transactions.map((Map<String, dynamic> t) {
                    final String f = (t['u_f_name'] as String? ?? '').trim();
                    final String rawL = (t['u_l_name'] as String? ?? '').trim();
                    final String l = rawL == '-' ? '' : rawL;
                    final String client = '$f $l'.trim();
                    final double amt =
                        double.tryParse((t['pay_amount'] ?? '0').toString()) ??
                            0;
                    final String method =
                        (t['pay_payment_method'] as String?) ?? 'cash';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldCard,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: <Widget>[
                            const CircleAvatar(
                              radius: 19,
                              backgroundColor: Color(0xFF06251B),
                              child: Icon(
                                Icons.receipt_rounded,
                                color: Colors.white70,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Job Payment (${client.isNotEmpty ? client : 'Client'})',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    method.toUpperCase(),
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.65),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '+${amt.round()} EGP',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
