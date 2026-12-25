import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import 'provider_home_screen.dart';
import 'provider_profile_screen.dart';
import 'provider_requests_screen.dart';
import 'provider_wallet_screen.dart';

/// Route: AppRoutes.providerHome ('/provider/home')
/// 4-tab Craftsman shell: Home | Requests | Wallet | Profile.
class ProviderShell extends StatefulWidget {
  const ProviderShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<ProviderShell> createState() => _ProviderShellState();
}

class _ProviderShellState extends State<ProviderShell> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const <Widget>[
          ProviderHomeScreen(),
          ProviderRequestsScreen(),
          ProviderWalletScreen(),
          ProviderProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF062C1F),
          border: Border(top: BorderSide(color: Color(0xFF104935), width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              children: <Widget>[
                _ProviderNavItem(
                  icon: Icons.home_rounded,
                  label: AppL10n.tr('Home'),
                  selected: _index == 0,
                  onTap: () => setState(() => _index = 0),
                ),
                _ProviderNavItem(
                  icon: Icons.receipt_long_rounded,
                  label: AppL10n.tr('Requests'),
                  selected: _index == 1,
                  onTap: () => setState(() => _index = 1),
                ),
                _ProviderNavItem(
                  icon: Icons.account_balance_wallet_rounded,
                  label: AppL10n.tr('Wallet'),
                  selected: _index == 2,
                  onTap: () => setState(() => _index = 2),
                ),
                _ProviderNavItem(
                  icon: Icons.person_outline_rounded,
                  label: AppL10n.tr('Profile'),
                  selected: _index == 3,
                  onTap: () => setState(() => _index = 3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProviderNavItem extends StatelessWidget {
  const _ProviderNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? const Color(0xFF0A4934) : Colors.white,
              ),
              child: Icon(
                icon,
                size: 18,
                color: selected ? AppColors.primary : const Color(0xFF062C1F),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? AppColors.primary
                    : Colors.white.withValues(alpha: 0.72),
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
