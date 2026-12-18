import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/session_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/constraint_graph_widget.dart';
import '../../widgets/responsive_frame.dart';

class RulesTab extends StatefulWidget {
  const RulesTab({super.key});

  @override
  State<RulesTab> createState() => _RulesTabState();
}

class _RulesTabState extends State<RulesTab> {
  String? _selectedMemberSub;
  String? _giverSub;
  String? _receiverSub;
  bool _mutual = true;
  String? _deletingRuleKey;

  void _syncDropdownDefaults(List<GroupMember> members) {
    if (members.isEmpty) {
      _giverSub = null;
      _receiverSub = null;
      return;
    }
    final subs = members.map((m) => m.sub).toSet();
    if (_giverSub == null || !subs.contains(_giverSub)) {
      _giverSub = members.first.sub;
    }
    if (_receiverSub == null || !subs.contains(_receiverSub)) {
      _receiverSub = members.length > 1 ? members[1].sub : members.first.sub;
    }
  }

  String _inspectHint(
    List<GroupMember> members,
    List<ExclusionEdge> exclusions,
  ) {
    if (_selectedMemberSub == null) {
      return 'Tap any participant node to highlight their exclusions. Pinch or drag to explore.';
    }
    final selected =
        members.where((m) => m.sub == _selectedMemberSub).firstOrNull;
    if (selected == null) {
      return 'Tap any participant node to highlight their exclusions.';
    }
    final blockedNames = <String>{};
    for (final e in exclusions) {
      if (e.from == selected.sub ||
          e.from.toLowerCase() == selected.name.toLowerCase()) {
        final target = members
            .where((m) =>
                m.sub == e.to || m.name.toLowerCase() == e.to.toLowerCase())
            .firstOrNull;
        blockedNames.add(target?.name ?? 'Participant');
      }
      if (e.to == selected.sub ||
          e.to.toLowerCase() == selected.name.toLowerCase()) {
        final source = members
            .where((m) =>
                m.sub == e.from || m.name.toLowerCase() == e.from.toLowerCase())
            .firstOrNull;
        blockedNames.add(source?.name ?? 'Participant');
      }
    }
    if (blockedNames.isEmpty) {
      return '${selected.name} has no active exclusion rules.';
    }
    return '${selected.name} cannot match with: ${blockedNames.join(', ')}.';
  }

  Future<void> _onAddRule(SessionProvider session) async {
    final giver = _giverSub;
    final receiver = _receiverSub;
    if (giver == null || receiver == null) return;

    if (giver == receiver) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select two different participants.'),
        ),
      );
      return;
    }

    final ok = await session.addExclusionRule(
      giverSub: giver,
      receiverSub: receiver,
      mutual: _mutual,
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exclusion rule added.')),
      );
    } else if (session.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(session.errorMessage!)),
      );
    }
  }

  Future<void> _onDeleteRule(
    SessionProvider session,
    ExclusionRuleDisplay rule,
  ) async {
    if (_deletingRuleKey != null) return;
    setState(() => _deletingRuleKey = rule.key);

    final ok = await session.removeExclusionRule(
      giverSub: rule.giverSub,
      receiverSub: rule.receiverSub,
      mutual: rule.mutual,
    );

    if (!mounted) return;
    setState(() => _deletingRuleKey = null);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Removed rule: ${rule.giverName} ${rule.mutual ? '⇄' : '→'} ${rule.receiverName}',
          ),
        ),
      );
    } else if (session.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerCrimson,
          content: Text(session.errorMessage!),
        ),
      );
    }
  }

  Widget _buildDropdownColumn({
    required String label,
    required String keyPrefix,
    required String? value,
    required List<GroupMember> members,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelMd()),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          key: ValueKey('${keyPrefix}_$value'),
          initialValue: value,
          isExpanded: true,
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
          ),
          items: members
              .map(
                (m) => DropdownMenuItem(
                  value: m.sub,
                  child: Text(
                    m.name,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMd(color: AppColors.onSurface),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final health = session.groupHealth;
    final validation = session.constraintValidation;
    final members = health?.members ?? const <GroupMember>[];
    final exclusions = health?.exclusions ?? const <ExclusionEdge>[];
    final isFeasible = validation?.feasible ?? true;
    final displayRules = ExclusionRuleDisplay.buildList(
      members: members,
      exclusions: exclusions,
    );

    _syncDropdownDefaults(members);

    return RefreshIndicator(
      color: AppColors.crimsonPrimary,
      onRefresh: () => session.refreshDashboard(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Top Card: Constraint Graph
          FestiveCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.hub_outlined,
                              color: AppColors.crimsonPrimary,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Constraint Graph',
                                maxLines: 1,
                                style: AppTypography.titleMd(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isFeasible
                                  ? AppColors.successContainer
                                  : AppColors.errorContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isFeasible
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.warning_amber_rounded,
                                  size: 13,
                                  color: isFeasible
                                      ? AppColors.emeraldGreen
                                      : AppColors.dangerCrimson,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isFeasible ? 'Feasible' : 'Conflict',
                                  style: AppTypography.labelSm(
                                    color: isFeasible
                                        ? AppColors.onSuccessContainer
                                        : AppColors.onErrorContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!session.isAdmin)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warmCream,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.outlineVariant,
                                ),
                              ),
                              child: Text(
                                'View-only',
                                style: AppTypography.labelSm(),
                              ),
                            ),
                          Text(
                            '${members.length} members',
                            style: AppTypography.labelMd(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ConstraintGraphWidget(
                  members: members,
                  exclusions: exclusions,
                  selectedMemberSub: _selectedMemberSub,
                  adminSub: session.adminSub,
                  isInfeasible: !isFeasible,
                  conflictMessage: validation?.conflict,
                  onSelectMember: (member) {
                    setState(() {
                      _selectedMemberSub = member?.sub;
                    });
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  _inspectHint(members, exclusions),
                  style: AppTypography.bodyMd(),
                ),
              ],
            ),
          ),

          // Admin-only Controls: Add Exclusion Rule + Impossible Draw Alert Sheet
          if (session.isAdmin) ...[
            const SizedBox(height: 16),
            FestiveCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Add Exclusion Rule',
                            style: AppTypography.titleMd(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.star_rounded,
                        color: AppColors.warmGold,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (members.length < 2)
                    Text(
                      'Invite at least 2 participants before adding exclusion rules.',
                      style: AppTypography.bodyMd(),
                    )
                  else ...[
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final sideBySide = constraints.maxWidth >= 380;
                        if (sideBySide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: _buildDropdownColumn(
                                  label: 'Giver',
                                  keyPrefix: 'giver',
                                  value: _giverSub,
                                  members: members,
                                  onChanged: (val) =>
                                      setState(() => _giverSub = val),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 8,
                                  right: 8,
                                  bottom: 12,
                                ),
                                child: Text(
                                  'Cannot give to',
                                  style: AppTypography.labelMd(
                                    color: AppColors.crimsonPrimary,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: _buildDropdownColumn(
                                  label: 'Receiver',
                                  keyPrefix: 'receiver',
                                  value: _receiverSub,
                                  members: members,
                                  onChanged: (val) =>
                                      setState(() => _receiverSub = val),
                                ),
                              ),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildDropdownColumn(
                              label: 'Giver',
                              keyPrefix: 'giver',
                              value: _giverSub,
                              members: members,
                              onChanged: (val) =>
                                  setState(() => _giverSub = val),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _mutual
                                      ? '⇄ Cannot match with'
                                      : '→ Cannot give to',
                                  style: AppTypography.labelMd(
                                    color: AppColors.crimsonPrimary,
                                  ),
                                ),
                              ),
                            ),
                            _buildDropdownColumn(
                              label: 'Receiver',
                              keyPrefix: 'receiver',
                              value: _receiverSub,
                              members: members,
                              onChanged: (val) =>
                                  setState(() => _receiverSub = val),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch.adaptive(
                                value: _mutual,
                                activeTrackColor: AppColors.crimsonPrimary,
                                onChanged: (v) => setState(() => _mutual = v),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Mutual pair',
                                style: AppTypography.labelLg(),
                              ),
                            ],
                          ),
                          ElevatedButton(
                            onPressed: session.isBusy
                                ? null
                                : () => _onAddRule(session),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                            ),
                            child: Text(
                              session.isBusy ? 'Saving…' : 'Add Rule',
                              style: AppTypography.labelLg(
                                color: AppColors.onGold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Crimson Alert Sheet when validate_constraints returns feasible: false
            if (!isFeasible) ...[
              const SizedBox(height: 16),
              FestiveCard(
                padding: const EdgeInsets.all(16),
                backgroundColor: AppColors.errorContainer,
                borderColor: AppColors.dangerCrimson,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.dangerCrimson,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Impossible Draw Detected',
                            style: AppTypography.titleMd(
                              color: AppColors.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      validation?.conflict ??
                          'Current exclusion rules leave no valid Secret Santa cycle.',
                      style: AppTypography.bodyMd(
                        color: AppColors.onErrorContainer,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: session.isBusy
                            ? null
                            : () => session.refreshDashboard(),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.snowWhite,
                          foregroundColor: AppColors.dangerCrimson,
                          side:
                              const BorderSide(color: AppColors.dangerCrimson),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Re-validate Graph',
                          style: AppTypography.labelLg(
                            color: AppColors.dangerCrimson,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],

          // Active Exclusion Rules List Card (visible to all, delete icon for Admin only)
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.rule_folder_outlined,
                            color: AppColors.crimsonPrimary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Active Exclusion Rules',
                                maxLines: 1,
                                style: AppTypography.titleMd(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Text(
                          '${displayRules.length} ${displayRules.length == 1 ? 'rule' : 'rules'}',
                          style: AppTypography.labelSm(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (displayRules.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    child: Text(
                      'No exclusion rules added yet.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMd(),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: displayRules.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final rule = displayRules[idx];
                      final isDeleting = _deletingRuleKey == rule.key;

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '${rule.giverName}  ${rule.mutual ? '⇄' : '→'}  ${rule.receiverName}',
                                    style: AppTypography.labelLg(),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: rule.mutual
                                          ? AppColors.primaryContainer
                                          : AppColors.goldContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      rule.mutual ? 'Mutual' : 'One-way',
                                      style: AppTypography.labelSm(
                                        color: rule.mutual
                                            ? AppColors.onPrimaryContainer
                                            : AppColors.onGoldContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (session.isAdmin) ...[
                              const SizedBox(width: 6),
                              if (isDeleting)
                                const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.dangerCrimson,
                                    ),
                                  ),
                                )
                              else
                                IconButton(
                                  onPressed: _deletingRuleKey != null
                                      ? null
                                      : () => _onDeleteRule(session, rule),
                                  tooltip: 'Remove rule',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.dangerCrimson,
                                    size: 20,
                                  ),
                                ),
                            ],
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
    );
  }
}
