import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/session_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_frame.dart';
import '../get_started_screen.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  Future<void> _openWishlistEditor(
    BuildContext context,
    SessionProvider session,
  ) async {
    final controller = TextEditingController(
      text: session.wishlist.join(', '),
    );
    final updated = await showDialog<List<String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.snowWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.outline, width: 2),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('My Private Wishlist', style: AppTypography.headlineMd()),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter gift ideas separated by commas. Visible only to your Secret Santa.',
                style: AppTypography.bodyMd(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText:
                      'e.g. Insulated Travel Mug, Sci-Fi Book, Coffee Beans',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: AppTypography.labelLg(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final items = controller.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              Navigator.of(ctx).pop(items);
            },
            child: Text(
              'Save Wishlist',
              style: AppTypography.labelLg(color: AppColors.onGold),
            ),
          ),
        ],
      ),
    );
    controller.dispose();

    if (updated != null) {
      await session.updateWishlist(updated);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Private wishlist updated!')),
        );
      }
    }
  }

  Future<void> _confirmLeaveExchange(
    BuildContext context,
    SessionProvider session,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.snowWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.dangerCrimson, width: 2),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Confirm Leave Exchange?',
            style: AppTypography.headlineMd(color: AppColors.dangerCrimson),
          ),
        ),
        content: SingleChildScrollView(
          child: Text(
            'Leaving will repair the exchange with minimal disruption. Only the affected person will be notified so everyone else’s pairing stays private.',
            style: AppTypography.bodyMd(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Stay in Group',
              style: AppTypography.labelLg(color: AppColors.onSurfaceVariant),
            ),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.dangerCrimson,
              side: const BorderSide(color: AppColors.dangerCrimson),
            ),
            child: Text(
              'Leave Exchange',
              style: AppTypography.labelLg(color: AppColors.dangerCrimson),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final ok = await session.leaveExchange();
    if (!context.mounted) return;
    if (!ok && session.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(session.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final reassigned = session.myMatch?.reassigned ?? false;

    final displayName =
        session.userName.isNotEmpty ? session.userName : 'Participant';
    final initial = displayName.substring(0, 1).toUpperCase();

    final subtitleParts = <String>[];
    if (session.userEmail.isNotEmpty) {
      subtitleParts.add(session.userEmail);
    } else if (session.isKidsAccount) {
      subtitleParts.add('Kids Account');
    }
    if (session.userCity.isNotEmpty) {
      subtitleParts.add(session.userCity);
    }
    final subtitle = subtitleParts.isNotEmpty
        ? subtitleParts.join(' · ')
        : 'Group: ${session.groupId}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // Top Amber Toast Banner when reassigned == true
        if (reassigned) ...[
          Material(
            color: AppColors.goldContainer,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: () => session.setTabIndex(1),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.warmGold, width: 2),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.warmGold,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.notifications_active_outlined,
                        color: AppColors.onGold,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your assignment was updated due to a group change. Tap to view your new match.',
                        style: AppTypography.bodyMd(
                          color: AppColors.onGoldContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.onGoldContainer,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Profile Card
        FestiveCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryContainer,
                      border: Border.all(color: AppColors.warmGold, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: AppTypography.headlineLg(
                        color: AppColors.crimsonPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            displayName,
                            style: AppTypography.headlineMd(),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTypography.bodyMd(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          size: 16,
                          color: AppColors.emeraldGreen,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            session.isKidsAccount
                                ? 'Verified via Kids Roster'
                                : 'Verified via Email OTP',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelMd(
                              color: AppColors.onSuccessContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (session.isAdmin)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Organizer (Admin)',
                        style: AppTypography.labelMd(
                          color: AppColors.onGoldContainer,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Interactive Card: My Private Wishlist
        Material(
          color: AppColors.snowWhite,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: () => _openWishlistEditor(context, session),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.outline, width: 2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.checklist_rounded,
                      color: AppColors.crimsonPrimary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('My Private Wishlist', style: AppTypography.titleMd()),
                        const SizedBox(height: 2),
                        Text(
                          '${session.wishlist.length} ${session.wishlist.length == 1 ? 'item' : 'items'} · Visible only to your Santa',
                          style: AppTypography.bodyMd(),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.crimsonPrimary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),

        if (!session.isKidsAccount) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const GetStartedScreen(allowReturn: true),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.snowWhite,
                foregroundColor: AppColors.crimsonPrimary,
                side: const BorderSide(color: AppColors.outline, width: 2),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: Text(
                'Create / Join Another Party',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLg(color: AppColors.crimsonPrimary),
              ),
            ),
          ),
        ],

        const SizedBox(height: 16),

        // Danger Zone Card: Leave Group
        FestiveCard(
          padding: const EdgeInsets.all(18),
          borderColor: AppColors.dangerCrimson,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Leave Group',
                style: AppTypography.titleMd(color: AppColors.dangerCrimson),
              ),
              const SizedBox(height: 4),
              Text(
                'Only the minimum affected person will be notified so everyone else’s pairing stays private.',
                style: AppTypography.bodyMd(),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: session.isBusy
                      ? null
                      : () => _confirmLeaveExchange(context, session),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dangerCrimson,
                    side: const BorderSide(
                      color: AppColors.dangerCrimson,
                      width: 2,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: Text(
                    'Leave Exchange',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelLg(
                      color: AppColors.dangerCrimson,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Simple Sign Out button
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: () => session.signOut(),
            icon: const Icon(
              Icons.power_settings_new_rounded,
              size: 18,
              color: AppColors.onSurfaceVariant,
            ),
            label: Text(
              'Sign Out',
              style: AppTypography.labelLg(color: AppColors.onSurfaceVariant),
            ),
          ),
        ),
      ],
    );
  }
}
