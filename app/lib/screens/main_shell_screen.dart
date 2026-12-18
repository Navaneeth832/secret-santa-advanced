import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/session_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_frame.dart';
import '../widgets/santa_header.dart';
import 'get_started_screen.dart';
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

  Future<void> _showPartyPicker(SessionProvider session) async {
    final groups = session.userGroups;
    if (groups.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.snowWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Switch Party', style: AppTypography.headlineMd()),
              const SizedBox(height: 4),
              Text(
                'Choose one of your joined Secret Santa exchanges.',
                style: AppTypography.bodyMd(),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: groups.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final g = groups[i];
                    final isCurrent = g.groupId == session.groupId;
                    final isGroupAdmin = g.isUserAdmin(session.authSub);
                    return Material(
                      color: isCurrent
                          ? AppColors.primaryContainer
                          : AppColors.warmCream,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          Navigator.of(ctx).pop();
                          if (!isCurrent) {
                            session.selectGroup(g);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isCurrent
                                  ? AppColors.crimsonPrimary
                                  : AppColors.outlineVariant,
                              width: isCurrent ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      g.groupName.isNotEmpty
                                          ? g.groupName
                                          : g.groupId,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.titleMd(),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${g.groupId}${g.budgetCap.isNotEmpty ? ' · ${g.budgetCap}' : ''}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.bodyMd(),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (isGroupAdmin)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.goldContainer,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Host',
                                    style: AppTypography.labelSm(
                                      color: AppColors.onGoldContainer,
                                    ),
                                  ),
                                ),
                              if (isCurrent) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.crimsonPrimary,
                                  size: 20,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openCreateOrJoinAnotherParty() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const GetStartedScreen(allowReturn: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final groupTitle = session.groupName.isNotEmpty
        ? session.groupName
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
              trailingAction: PopupMenuButton<String>(
                tooltip: 'Party options',
                color: AppColors.snowWhite,
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                padding: EdgeInsets.zero,
                onSelected: (value) {
                  switch (value) {
                    case 'switch':
                      _showPartyPicker(session);
                      break;
                    case 'another':
                      _openCreateOrJoinAnotherParty();
                      break;
                    case 'signout':
                      session.signOut();
                      break;
                  }
                },
                itemBuilder: (_) => [
                  if (session.userGroups.length > 1)
                    PopupMenuItem<String>(
                      value: 'switch',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.swap_horiz_rounded,
                            size: 18,
                            color: AppColors.crimsonPrimary,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Switch Party (${session.userGroups.length})',
                            style: AppTypography.bodyMd(
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (!session.isKidsAccount)
                    PopupMenuItem<String>(
                      value: 'another',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.add_circle_outline_rounded,
                            size: 18,
                            color: AppColors.crimsonPrimary,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Create / Join Another Party',
                            style: AppTypography.bodyMd(
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  PopupMenuItem<String>(
                    value: 'signout',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.logout_rounded,
                          size: 18,
                          color: AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Sign Out',
                          style: AppTypography.bodyMd(
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                bottom: false,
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
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? activeIcon : icon, color: color, size: 22),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: AppTypography.labelMd(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
