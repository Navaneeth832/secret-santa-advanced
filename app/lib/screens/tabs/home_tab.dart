import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/session_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_frame.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  Future<void> _onRunDraw(BuildContext context, SessionProvider session) async {
    final confirmed = await showDialog<bool>(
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
          child: Text('Run Secret Santa Draw?', style: AppTypography.headlineMd()),
        ),
        content: SingleChildScrollView(
          child: Text(
            'This will privately assign every participant in ${session.groupHealth?.groupName ?? session.groupId} while respecting all exclusion rules. Pairings stay hidden even from you.',
            style: AppTypography.bodyMd(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: AppTypography.labelLg(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Run Draw',
              style: AppTypography.labelLg(color: AppColors.onGold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final created = await session.runSecretSantaDraw();
    if (!context.mounted) return;

    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Draw complete! $created secret pairings created in Zero-Leak Mode.',
          ),
        ),
      );
    } else if (session.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(session.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final health = session.groupHealth;
    final validation = session.constraintValidation;

    final total = health?.totalParticipants ?? 0;
    final wishlistsReady = health?.wishlistsReady ?? 0;
    final exclusionsCount = health?.exclusionsCount ?? 0;
    final giftsPurchased = health?.giftsPurchased ?? 0;
    final reassignments = health?.reassignmentsCount ?? 0;
    final drawActive = health?.drawActive ?? false;
    final feasible = validation?.feasible ?? true;

    final canRunDraw =
        session.isAdmin && feasible && !drawActive && total >= 2 && !session.isBusy;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: AppColors.crimsonPrimary,
            onRefresh: () => session.refreshDashboard(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              children: [
                if (session.isBusy && health == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.crimsonPrimary,
                      ),
                    ),
                  ),

                // Main Status Banner Card
                FestiveCard(
                  padding: const EdgeInsets.all(18),
                  borderColor:
                      feasible ? AppColors.outline : AppColors.dangerCrimson,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: feasible
                                    ? AppColors.successContainer
                                    : AppColors.errorContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    feasible
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.warning_amber_rounded,
                                    size: 16,
                                    color: feasible
                                        ? AppColors.emeraldGreen
                                        : AppColors.dangerCrimson,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      feasible
                                          ? 'Graph Feasible'
                                          : 'Conflict Found',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.labelMd(
                                        color: feasible
                                            ? AppColors.onSuccessContainer
                                            : AppColors.onErrorContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: AppColors.goldContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              drawActive ? Icons.verified_rounded : Icons.park,
                              size: 18,
                              color: AppColors.onGoldContainer,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        !feasible
                            ? (validation?.conflict ??
                                'Exclusion rules make a valid draw impossible.')
                            : drawActive
                                ? 'Draw is active for all $total participants. Pairings are locked in Zero-Leak Mode.'
                                : total < 2
                                    ? 'Invite at least 2 participants to run the Secret Santa draw.'
                                    : 'All $total participants can be matched without breaking any rules.',
                        style: AppTypography.bodyLg(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 2x2 Aggregate Metric Card Grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.02,
                  children: [
                    _MetricCard(
                      icon: Icons.checklist_rounded,
                      iconBg: AppColors.primaryContainer,
                      iconColor: AppColors.crimsonPrimary,
                      trailingIcon: Icons.star_rounded,
                      trailingColor: AppColors.warmGold,
                      value: '$wishlistsReady / $total',
                      label: 'Wishlists Ready',
                    ),
                    _MetricCard(
                      icon: Icons.rule_rounded,
                      iconBg: AppColors.goldContainer,
                      iconColor: AppColors.onGoldContainer,
                      trailingIcon: Icons.notifications_active_outlined,
                      trailingColor: AppColors.crimsonPrimary,
                      value: '$exclusionsCount Active',
                      label: 'Exclusion Rules',
                    ),
                    _MetricCard(
                      icon: Icons.card_giftcard_rounded,
                      iconBg: AppColors.primaryContainer,
                      iconColor: AppColors.crimsonPrimary,
                      trailingIcon: Icons.forest_outlined,
                      trailingColor: AppColors.emeraldGreen,
                      value: '$giftsPurchased / $total',
                      label: 'Gifts Purchased',
                    ),
                    _MetricCard(
                      icon: Icons.sync_lock_rounded,
                      iconBg: AppColors.primaryContainer,
                      iconColor: AppColors.winterBlue,
                      trailingIcon: Icons.ac_unit_rounded,
                      trailingColor: AppColors.winterBlue,
                      value: '$reassignments Changes',
                      label: 'Reassignments',
                    ),
                  ],
                ),

                if (health != null && health.members.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  FestiveCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Participants (${health.members.length})',
                                style: AppTypography.titleMd(),
                              ),
                              if (health.budgetCap.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.goldContainer,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${health.budgetCap} · ${health.exchangeDate}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelSm(
                                      color: AppColors.onGoldContainer,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: health.members.map((m) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warmCream,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.outlineVariant,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircleAvatar(
                                    radius: 10,
                                    backgroundColor: m.isAdmin
                                        ? AppColors.goldContainer
                                        : AppColors.primaryContainer,
                                    child: Text(
                                      m.initial,
                                      style: AppTypography.labelSm(
                                        color: m.isAdmin
                                            ? AppColors.onGoldContainer
                                            : AppColors.crimsonPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      m.isAdmin ? '${m.name} (Host)' : m.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.labelMd(
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Docked Admin-Only CTA above bottom navigation
        if (session.isAdmin)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            color: AppColors.warmCream,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: canRunDraw ? () => _onRunDraw(context, session) : null,
                style: ElevatedButton.styleFrom(
                  disabledBackgroundColor:
                      AppColors.outlineVariant.withValues(alpha: 0.7),
                  disabledForegroundColor: AppColors.onSurfaceVariant,
                ),
                icon: Icon(
                  drawActive ? Icons.check_circle_rounded : Icons.auto_awesome,
                  size: 20,
                ),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    drawActive
                        ? 'Draw Complete · Matches Locked'
                        : !feasible
                            ? 'Resolve Conflict to Run Draw'
                            : 'Run Secret Santa Draw',
                    maxLines: 1,
                    style: AppTypography.labelLg(
                      color: canRunDraw
                          ? AppColors.onGold
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final IconData trailingIcon;
  final Color trailingColor;
  final String value;
  final String label;

  const _MetricCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.trailingIcon,
    required this.trailingColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return FestiveCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              Icon(trailingIcon, color: trailingColor, size: 18),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: AppTypography.headlineLg(),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppTypography.bodyMd(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
