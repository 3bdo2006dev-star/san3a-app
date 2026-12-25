import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/home_repository.dart';
import '../../state/bookings_controller.dart';
import '../../state/chat_controller.dart';
import '../account/profile_screen.dart';
import '../bookings/bookings_screen.dart';
import '../chat/chat_list_screen.dart';
import '../home/home_screen.dart';

/// Main bottom-navigation shell matching Frame 8, Frame 12, Frame 13, Frame 14:
/// Home | Orders | Inbox | Account.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.homeRepository,
    this.initialIndex = 0,
  });

  final HomeRepository homeRepository;
  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    final BookingsController bookings = BookingsController.instance;
    final ChatController chat = ChatController.instance;

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: <Widget>[
          HomeScreen(
            repository: widget.homeRepository,
            onOpenAccountTab: () => setState(() => _index = 3),
          ),
          const BookingsScreen(),
          const ChatListScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[bookings, chat]),
        builder: (BuildContext context, _) {
          return Container(
            decoration: const BoxDecoration(
              color: Color(0xFF073324),
              border: Border(
                top: BorderSide(color: Color(0xFF0F4C37), width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 66,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: <Widget>[
                    _NavItem(
                      icon: Icons.home_rounded,
                      label: AppL10n.tr('Home'),
                      selected: _index == 0,
                      onTap: () => setState(() => _index = 0),
                    ),
                    _NavItem(
                      icon: Icons.engineering_rounded,
                      label: AppL10n.tr('Orders'),
                      selected: _index == 1,
                      onTap: () => setState(() => _index = 1),
                    ),
                    _NavItem(
                      icon: Icons.chat_bubble_rounded,
                      label: AppL10n.tr('Inbox'),
                      selected: _index == 2,
                      onTap: () => setState(() => _index = 2),
                    ),
                    _NavItem(
                      icon: Icons.person_outline_rounded,
                      label: AppL10n.tr('Account'),
                      selected: _index == 3,
                      onTap: () => setState(() => _index = 3),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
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
                color: selected ? AppColors.primary : Colors.white,
              ),
              child: Icon(
                icon,
                size: 18,
                color: const Color(0xFF073324),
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
