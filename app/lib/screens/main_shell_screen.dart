import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/session_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_frame.dart';
import '../widgets/santa_header.dart';
import 'tabs/home_tab.dart';
import 'tabs/my_match_tab.dart';
import 'tabs/profile_tab.dart';
import 'tabs/rules_tab.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = context.read<SessionProvider>();
      if (session.groupHealth == null) {
        session.refreshDashboard();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final health = session.groupHealth;
    final groupTitle = (health != null && health.groupName.isNotEmpty)
        ? health.groupName
        : 'Secret Santa Exchange';

    final currentTab = session.currentTabIndex;

    return Scaffold(
      backgroundColor: AppColors.warmCream,
      body: ResponsiveFrame(
        child: Column(
          children: [
            SantaHeader(
              scriptTitle: groupTitle,
              groupCode: currentTab == 0 ? session.groupId : null,
            ),
            Expanded(
              child: IndexedStack(
                index: currentTab,
                children: const [
                  HomeTab(),
                  MyMatchTab(),
                  RulesTab(),
                  ProfileTab(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        color: AppColors.warmCream,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.snowWhite,
                border: Border(
                  top: BorderSide(color: AppColors.outline, width: 2),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      _NavTabItem(
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                        label: 'Home',
                        selected: currentTab == 0,
                        onTap: () => session.setTabIndex(0),
                      ),
                      _NavTabItem(
                        icon: Icons.card_giftcard_outlined,
                        activeIcon: Icons.card_giftcard_rounded,
                        label: 'My Match',
                        selected: currentTab == 1,
                        onTap: () => session.setTabIndex(1),
                      ),
                      _NavTabItem(
                        icon: Icons.rule_outlined,
                        activeIcon: Icons.rule_rounded,
                        label: 'Rules',
                        selected: currentTab == 2,
                        onTap: () => session.setTabIndex(2),
                      ),
                      _NavTabItem(
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Profile',
                        selected: currentTab == 3,
                        onTap: () => session.setTabIndex(3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? AppColors.crimsonPrimary : AppColors.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? activeIcon : icon, color: color, size: 22),
              const SizedBox(height: 3),
              Text(
                label,
                style: AppTypography.labelMd(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
