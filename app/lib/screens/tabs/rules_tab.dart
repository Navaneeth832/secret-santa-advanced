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
      return 'Tap any participant to inspect their active exclusions.';
    }
    final selected = members.where((m) => m.sub == _selectedMemberSub).firstOrNull;
    if (selected == null) {
      return 'Tap any participant to inspect their active exclusions.';
    }
    final blockedNames = <String>{};
    for (final e in exclusions) {
      if (e.from == selected.sub || e.from.toLowerCase() == selected.name.toLowerCase()) {
        final target = members
            .where((m) => m.sub == e.to || m.name.toLowerCase() == e.to.toLowerCase())
            .firstOrNull;
        blockedNames.add(target?.name ?? e.to);
      }
      if (e.to == selected.sub || e.to.toLowerCase() == selected.name.toLowerCase()) {
        final source = members
            .where((m) => m.sub == e.from || m.name.toLowerCase() == e.from.toLowerCase())
            .firstOrNull;
        blockedNames.add(source?.name ?? e.from);
      }
    }
    if (blockedNames.isEmpty) {
      return '${selected.name} has no active "Cannot match" exclusions.';
    }
    return '${selected.name} has active exclusions with: ${blockedNames.join(', ')}.';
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

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final health = session.groupHealth;
    final validation = session.constraintValidation;
    final members = health?.members ?? const <GroupMember>[];
    final exclusions = health?.exclusions ?? const <ExclusionEdge>[];
    final isFeasible = validation?.feasible ?? true;

    _syncDropdownDefaults(members);

    return RefreshIndicator(
      color: AppColors.crimsonPrimary,
      onRefresh: () => session.refreshDashboard(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          // Top Card: Constraint Graph
          FestiveCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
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
                            child: Text(
                              'Constraint Graph',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleMd(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!session.isAdmin) ...[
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
                          const SizedBox(width: 8),
                        ],
                        Text(
                          '${members.length} participants',
                          style: AppTypography.labelMd(),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ConstraintGraphWidget(
                  members: members,
                  exclusions: exclusions,
                  selectedMemberSub: _selectedMemberSub,
                  onSelectMember: (member) {
                    setState(() {
                      _selectedMemberSub =
                          _selectedMemberSub == member.sub ? null : member.sub;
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Add Exclusion Rule', style: AppTypography.titleMd()),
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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Giver', style: AppTypography.labelMd()),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                key: ValueKey('giver_$_giverSub'),
                                initialValue: _giverSub,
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
                                          style: AppTypography.bodyMd(
                                            color: AppColors.onSurface,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _giverSub = val),
                              ),
                            ],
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Receiver', style: AppTypography.labelMd()),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                key: ValueKey('receiver_$_receiverSub'),
                                initialValue: _receiverSub,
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
                                          style: AppTypography.bodyMd(
                                            color: AppColors.onSurface,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _receiverSub = val),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Switch.adaptive(
                                value: _mutual,
                                activeTrackColor: AppColors.crimsonPrimary,
                                onChanged: (v) => setState(() => _mutual = v),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Mutual pair',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelLg(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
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
                          side: const BorderSide(color: AppColors.dangerCrimson),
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
        ],
      ),
    );
  }
}
