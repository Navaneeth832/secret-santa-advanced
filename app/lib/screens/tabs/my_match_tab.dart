import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/session_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gift_box_illustration.dart';
import '../../widgets/responsive_frame.dart';

class MyMatchTab extends StatefulWidget {
  const MyMatchTab({super.key});

  @override
  State<MyMatchTab> createState() => _MyMatchTabState();
}

class _MyMatchTabState extends State<MyMatchTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _pulseScale = Tween<double>(begin: 0.97, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = context.watch<SessionProvider>();
    final shouldAnimate = session.currentTabIndex == 1 &&
        session.myMatch != null &&
        !session.isMatchRevealed;
    if (shouldAnimate && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!shouldAnimate && _pulseController.isAnimating) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final health = session.groupHealth;
    final match = session.myMatch;

    return RefreshIndicator(
      color: AppColors.crimsonPrimary,
      onRefresh: () => session.refreshDashboard(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.92, end: 1.0).animate(animation),
                  child: child,
                ),
              );
            },
            child: match == null
                ? _buildWaitingView(session, health)
                : (!session.isMatchRevealed
                    ? _buildUnrevealedView(session, health)
                    : _buildRevealedView(context, session, health, match)),
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingView(SessionProvider session, GroupHealth? health) {
    final budget = session.budgetCap.isNotEmpty ? session.budgetCap : '\$25';
    final date =
        session.exchangeDate.isNotEmpty ? session.exchangeDate : 'Dec 25, 2026';

    return Column(
      key: const ValueKey('match_waiting'),
      children: [
        FestiveCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const GiftBoxIllustration(size: 140),
              const SizedBox(height: 16),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Waiting for the Draw',
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineLg(),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your Secret Santa match will appear here as soon as the organizer runs the draw.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMd(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed:
                      session.isBusy ? null : () => session.refreshDashboard(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.crimsonPrimary,
                    side: const BorderSide(
                      color: AppColors.crimsonPrimary,
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    'Check for Match',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelLg(
                      color: AppColors.crimsonPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildMetadataRow(budget, date),
      ],
    );
  }

  Widget _buildUnrevealedView(SessionProvider session, GroupHealth? health) {
    final budget = session.budgetCap.isNotEmpty ? session.budgetCap : '\$25';
    final date =
        session.exchangeDate.isNotEmpty ? session.exchangeDate : 'Dec 25, 2026';

    return Column(
      key: const ValueKey('match_unrevealed'),
      children: [
        FestiveCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              ScaleTransition(
                scale: _pulseScale,
                child: const GiftBoxIllustration(size: 160),
              ),
              const SizedBox(height: 18),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Your Secret Santa match is ready',
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineLg(),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Private to you. Not even the organizer can see this.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMd(),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: session.revealMatch,
                  style: ElevatedButton.styleFrom(
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  icon: const Icon(Icons.card_giftcard_rounded, size: 20),
                  label: Text(
                    'Tap to Unbox',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelLg(color: AppColors.onGold),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildMetadataRow(budget, date),
      ],
    );
  }

  Widget _buildMetadataRow(String budget, String date) {
    return Row(
      children: [
        Expanded(
          child: FestiveCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.goldContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.payments_outlined,
                    color: AppColors.onGoldContainer,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Budget cap',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSm(),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          budget,
                          style: AppTypography.titleLg(),
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FestiveCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.event_outlined,
                    color: AppColors.crimsonPrimary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Exchange Date',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSm(),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          date,
                          style: AppTypography.titleMd(),
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRevealedView(
    BuildContext context,
    SessionProvider session,
    GroupHealth? health,
    MatchResult match,
  ) {
    final budget = session.budgetCap.isNotEmpty ? session.budgetCap : '\$25';

    const itemIcons = [
      Icons.local_cafe_outlined,
      Icons.menu_book_outlined,
      Icons.card_giftcard_outlined,
      Icons.auto_awesome_outlined,
    ];
    const itemBg = [
      AppColors.primaryContainer,
      AppColors.goldContainer,
      AppColors.successContainer,
      AppColors.primaryContainer,
    ];
    const itemFg = [
      AppColors.crimsonPrimary,
      AppColors.onGoldContainer,
      AppColors.onSuccessContainer,
      AppColors.winterBlue,
    ];

    return Column(
      key: const ValueKey('match_revealed'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Recipient Card
        FestiveCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryContainer,
                  border: Border.all(color: AppColors.warmGold, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  match.receiverInitial,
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
                        match.receiverName,
                        style: AppTypography.headlineMd(),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: AppColors.crimsonPrimary,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                match.receiverCity.isEmpty
                                    ? 'City not listed'
                                    : match.receiverCity,
                                style: AppTypography.bodyMd(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                            color: AppColors.goldContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.payments_outlined,
                                size: 13,
                                color: AppColors.onGoldContainer,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$budget max',
                                style: AppTypography.labelSm(
                                  color: AppColors.onGoldContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Private Wishlist Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Private Wishlist',
                  style: AppTypography.titleLg(),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${match.wishlist.length} ${match.wishlist.length == 1 ? 'item' : 'items'}',
                style: AppTypography.labelMd(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        if (match.wishlist.isEmpty)
          FestiveCard(
            padding: const EdgeInsets.all(16),
            child: Text(
              '${match.receiverName} has not added wishlist items yet. Feel free to surprise them within $budget!',
              style: AppTypography.bodyMd(),
            ),
          )
        else
          ...List.generate(match.wishlist.length, (i) {
            final item = match.wishlist[i];
            final parts = item.split('—');
            final title = parts.first.trim();
            final subtitle = parts.length > 1
                ? parts.sublist(1).join('—').trim()
                : 'Requested gift idea';

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FestiveCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: itemBg[i % itemBg.length],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        itemIcons[i % itemIcons.length],
                        color: itemFg[i % itemFg.length],
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTypography.titleMd(),
                            softWrap: true,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: AppTypography.bodyMd(),
                            softWrap: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

        const SizedBox(height: 10),

        // Bottom Card: Mark Gift as Purchased
        FestiveCard(
          padding: const EdgeInsets.all(16),
          borderColor:
              match.purchased ? AppColors.emeraldGreen : AppColors.outline,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Mark Gift as Purchased',
                      style: AppTypography.titleMd(),
                    ),
                  ),
                  Switch.adaptive(
                    value: match.purchased,
                    activeTrackColor: AppColors.emeraldGreen,
                    onChanged: (val) async {
                      final ok = await session.toggleGiftPurchased(val);
                      if (!ok &&
                          context.mounted &&
                          session.errorMessage != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(session.errorMessage!)),
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Protects this match from being disturbed if someone drops out.',
                style: AppTypography.bodyMd(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
