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
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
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
    final budget = (health?.budgetCap.isNotEmpty ?? false)
        ? health!.budgetCap
        : '\$25';
    final date = (health?.exchangeDate.isNotEmpty ?? false)
        ? health!.exchangeDate
        : 'Dec 25, 2026';

    return Column(
      key: const ValueKey('match_waiting'),
      children: [
        FestiveCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const GiftBoxIllustration(size: 140),
              const SizedBox(height: 16),
              Text(
                'Waiting for the Draw',
                textAlign: TextAlign.center,
                style: AppTypography.headlineLg(),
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
    final budget = (health?.budgetCap.isNotEmpty ?? false)
        ? health!.budgetCap
        : '\$25';
    final date = (health?.exchangeDate.isNotEmpty ?? false)
        ? health!.exchangeDate
        : 'Dec 25, 2026';

    return Column(
      key: const ValueKey('match_unrevealed'),
      children: [
        FestiveCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              ScaleTransition(
                scale: _pulseScale,
                child: const GiftBoxIllustration(size: 160),
              ),
              const SizedBox(height: 20),
              Text(
                'Your Secret Santa match is ready',
                textAlign: TextAlign.center,
                style: AppTypography.headlineLg(),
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
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.goldContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.payments_outlined,
                    color: AppColors.onGoldContainer,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Budget cap', style: AppTypography.labelSm()),
                      Text(
                        budget,
                        style: AppTypography.titleLg(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FestiveCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.event_outlined,
                    color: AppColors.crimsonPrimary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Exchange Date', style: AppTypography.labelSm()),
                      Text(
                        date,
                        style: AppTypography.titleMd(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
    final budget = (health?.budgetCap.isNotEmpty ?? false)
        ? health!.budgetCap
        : '\$25';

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
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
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
                    Text(
                      match.receiverName,
                      style: AppTypography.headlineMd(),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: AppColors.crimsonPrimary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            match.receiverCity.isEmpty
                                ? 'City not listed'
                                : match.receiverCity,
                            style: AppTypography.bodyMd(),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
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
                      size: 14,
                      color: AppColors.onGoldContainer,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$budget max',
                      style: AppTypography.labelMd(
                        color: AppColors.onGoldContainer,
                      ),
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
              Text('Private Wishlist', style: AppTypography.titleLg()),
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
            final subtitle =
                parts.length > 1 ? parts.sublist(1).join('—').trim() : 'Requested gift idea';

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
                          Text(title, style: AppTypography.titleMd()),
                          const SizedBox(height: 2),
                          Text(subtitle, style: AppTypography.bodyMd()),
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
                      if (!ok && context.mounted && session.errorMessage != null) {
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
