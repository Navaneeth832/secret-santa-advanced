import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/session_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_frame.dart';
import '../widgets/santa_header.dart';

class GetStartedScreen extends StatefulWidget {
  final bool allowReturn;

  const GetStartedScreen({super.key, this.allowReturn = false});

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen> {
  final _partyCodeController = TextEditingController();

  @override
  void dispose() {
    _partyCodeController.dispose();
    super.dispose();
  }

  Future<void> _openCreatePartyModal() async {
    final session = context.read<SessionProvider>();
    final createdGroupId = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierColor: AppColors.onSurface.withValues(alpha: 0.5),
      builder: (_) => _CreatePartyDialog(
        defaultName: session.userName,
        defaultCity: session.userCity,
      ),
    );

    if (createdGroupId != null && createdGroupId.isNotEmpty && mounted) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: AppColors.onSurface.withValues(alpha: 0.5),
        builder: (_) => _InviteCodeCreatedDialog(groupId: createdGroupId),
      );
      if (widget.allowReturn && mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _openJoinPartyFlow() async {
    final code = _partyCodeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a party invite code.')),
      );
      return;
    }

    final session = context.read<SessionProvider>();
    final joined = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: AppColors.onSurface.withValues(alpha: 0.5),
      builder: (_) => _JoinPartyDetailsDialog(
        groupId: code,
        defaultName: session.userName,
        defaultCity: session.userCity,
      ),
    );

    if (joined == true &&
        widget.allowReturn &&
        mounted &&
        Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();

    return Scaffold(
      backgroundColor: AppColors.warmCream,
      body: ResponsiveFrame(
        child: Column(
          children: [
            SantaHeader(
              scriptTitle: widget.allowReturn ? 'Another Party' : 'Get Started',
              onBackTap: widget.allowReturn
                  ? () => Navigator.of(context).pop()
                  : null,
              onSignOutTap: widget.allowReturn ? null : () => session.signOut(),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  child: Column(
                    children: [
                      // Card 1: Create a Party
                      FestiveCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: AppColors.goldContainer,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: const Icon(
                                          Icons.auto_awesome,
                                          color: AppColors.onGoldContainer,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          'Host a New Exchange',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.labelMd(
                                            color: AppColors.onGoldContainer,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.card_giftcard_rounded,
                                  color: AppColors.warmGold,
                                  size: 20,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Create a Party',
                                style: AppTypography.headlineMd(),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Set up a private Secret Santa group, add exclusion rules, and invite friends.',
                              style: AppTypography.bodyMd(),
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: session.isBusy
                                    ? null
                                    : _openCreatePartyModal,
                                child: Text(
                                  '+ Create a Party',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelLg(
                                    color: AppColors.onGold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // OR Divider
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Divider(
                                color: AppColors.outlineVariant,
                                thickness: 1,
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'OR',
                                style: AppTypography.labelMd(),
                              ),
                            ),
                            const Expanded(
                              child: Divider(
                                color: AppColors.outlineVariant,
                                thickness: 1,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Card 2: Join a Party
                      FestiveCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryContainer,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.confirmation_number_outlined,
                                    color: AppColors.crimsonPrimary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Have an Invite Code?',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelMd(
                                      color: AppColors.crimsonPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Join a Party',
                                style: AppTypography.headlineMd(),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Enter the code shared by your organizer to join the exchange.',
                              style: AppTypography.bodyMd(),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _partyCodeController,
                              textAlign: TextAlign.center,
                              textCapitalization: TextCapitalization.characters,
                              style: AppTypography.monoMd(),
                              decoration: InputDecoration(
                                hintText: 'Enter party code (e.g. SANTA-26)',
                                hintStyle: AppTypography.bodyMd(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed:
                                    session.isBusy ? null : _openJoinPartyFlow,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.crimsonPrimary,
                                  side: const BorderSide(
                                    color: AppColors.crimsonPrimary,
                                    width: 2,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: Text(
                                  'Join Party',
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
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreatePartyDialog extends StatefulWidget {
  final String defaultName;
  final String defaultCity;

  const _CreatePartyDialog({
    required this.defaultName,
    required this.defaultCity,
  });

  @override
  State<_CreatePartyDialog> createState() => _CreatePartyDialogState();
}

class _CreatePartyDialogState extends State<_CreatePartyDialog> {
  late final TextEditingController _groupNameController;
  late final TextEditingController _budgetController;
  late final TextEditingController _dateController;
  late final TextEditingController _adminNameController;
  late final TextEditingController _cityController;

  @override
  void initState() {
    super.initState();
    _groupNameController = TextEditingController();
    _budgetController = TextEditingController(text: '\$25');
    _dateController = TextEditingController(text: 'Dec 25, 2026');
    _adminNameController = TextEditingController(text: widget.defaultName);
    _cityController = TextEditingController(text: widget.defaultCity);
  }

  @override
  void dispose() {
    _groupNameController.dispose();
    _budgetController.dispose();
    _dateController.dispose();
    _adminNameController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _pickExchangeDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year, 12, 25).isAfter(now)
          ? DateTime(now.year, 12, 25)
          : now.add(const Duration(days: 14)),
      firstDate: now,
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      _dateController.text =
          '${months[picked.month - 1]} ${picked.day}, ${picked.year}';
    }
  }

  Future<void> _submit() async {
    final groupName = _groupNameController.text.trim();
    final budget = _budgetController.text.trim();
    final date = _dateController.text.trim();
    final adminName = _adminNameController.text.trim();
    final city = _cityController.text.trim();

    if (groupName.isEmpty || adminName.isEmpty || city.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in Group Name, Your Name, and City.'),
        ),
      );
      return;
    }

    final session = context.read<SessionProvider>();
    final groupId = await session.createParty(
      adminName: adminName,
      city: city,
      groupName: groupName,
      budgetCap: budget.isEmpty ? '\$25' : budget,
      exchangeDate: date.isEmpty ? 'Dec 25, 2026' : date,
    );

    if (!mounted) return;
    if (groupId != null) {
      Navigator.of(context).pop(groupId);
    } else if (session.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(session.errorMessage!)),
      );
    }
  }

  Widget _buildBudgetField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Budget Cap', style: AppTypography.labelLg()),
        const SizedBox(height: 6),
        TextField(
          controller: _budgetController,
          decoration: const InputDecoration(
            hintText: 'e.g. \$25',
            prefixIcon: Icon(
              Icons.payments_outlined,
              color: AppColors.warmGold,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Exchange Date', style: AppTypography.labelLg()),
        const SizedBox(height: 6),
        TextField(
          controller: _dateController,
          readOnly: true,
          onTap: _pickExchangeDate,
          decoration: const InputDecoration(
            hintText: 'Dec 25, 2026',
            prefixIcon: Icon(
              Icons.calendar_today_outlined,
              color: AppColors.crimsonPrimary,
              size: 18,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAdminNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your Name', style: AppTypography.labelLg()),
        const SizedBox(height: 6),
        TextField(
          controller: _adminNameController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Organizer name',
          ),
        ),
      ],
    );
  }

  Widget _buildCityField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your City', style: AppTypography.labelLg()),
        const SizedBox(height: 6),
        TextField(
          controller: _cityController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'e.g. Kochi',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 408),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.snowWhite,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.outline, width: 2),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 330;

              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Create a Party',
                                  style: AppTypography.headlineLg(),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "You'll get a shareable invite code right after creating.",
                                style: AppTypography.bodyMd(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.warmCream,
                              border:
                                  Border.all(color: AppColors.outlineVariant),
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text('Group Name', style: AppTypography.labelLg()),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _groupNameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Winter Gift Exchange 2026',
                        prefixIcon: Icon(
                          Icons.celebration_outlined,
                          color: AppColors.crimsonPrimary,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (isNarrow) ...[
                      _buildBudgetField(),
                      const SizedBox(height: 14),
                      _buildDateField(),
                    ] else
                      Row(
                        children: [
                          Expanded(child: _buildBudgetField()),
                          const SizedBox(width: 12),
                          Expanded(child: _buildDateField()),
                        ],
                      ),
                    const SizedBox(height: 14),
                    if (isNarrow) ...[
                      _buildAdminNameField(),
                      const SizedBox(height: 14),
                      _buildCityField(),
                    ] else
                      Row(
                        children: [
                          Expanded(child: _buildAdminNameField()),
                          const SizedBox(width: 12),
                          Expanded(child: _buildCityField()),
                        ],
                      ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: session.isBusy ? null : _submit,
                        child: Text(
                          session.isBusy
                              ? 'Creating Exchange…'
                              : 'Create Exchange',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelLg(color: AppColors.onGold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Cancel',
                          style: AppTypography.labelLg(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _InviteCodeCreatedDialog extends StatefulWidget {
  final String groupId;

  const _InviteCodeCreatedDialog({required this.groupId});

  @override
  State<_InviteCodeCreatedDialog> createState() =>
      _InviteCodeCreatedDialogState();
}

class _InviteCodeCreatedDialogState extends State<_InviteCodeCreatedDialog> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.groupId));
    if (mounted) {
      setState(() => _copied = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 408),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.snowWhite,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.outline, width: 2),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AppColors.successContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppColors.emeraldGreen,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Party Created!', style: AppTypography.headlineLg()),
                ),
                const SizedBox(height: 6),
                Text(
                  'Share this invite code with friends and family so they can join your exchange.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMd(),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.warmGold, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            widget.groupId,
                            style: AppTypography.monoMd(
                              color: AppColors.crimsonPrimary,
                            ).copyWith(fontSize: 18),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: _copy,
                        icon: Icon(
                          _copied ? Icons.check_rounded : Icons.copy_rounded,
                          size: 16,
                          color: AppColors.crimsonPrimary,
                        ),
                        label: Text(
                          _copied ? 'Copied!' : 'Copy',
                          style: AppTypography.labelMd(
                            color: AppColors.crimsonPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Enter Party Dashboard',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelLg(color: AppColors.onGold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JoinPartyDetailsDialog extends StatefulWidget {
  final String groupId;
  final String defaultName;
  final String defaultCity;

  const _JoinPartyDetailsDialog({
    required this.groupId,
    required this.defaultName,
    required this.defaultCity,
  });

  @override
  State<_JoinPartyDetailsDialog> createState() =>
      _JoinPartyDetailsDialogState();
}

class _JoinPartyDetailsDialogState extends State<_JoinPartyDetailsDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _cityController;
  final _wishlistController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.defaultName);
    _cityController = TextEditingController(text: widget.defaultCity);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _wishlistController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final city = _cityController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your Display Name.')),
      );
      return;
    }

    final wishlist = _wishlistController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final session = context.read<SessionProvider>();
    final ok = await session.joinParty(
      groupId: widget.groupId,
      name: name,
      city: city,
      wishlist: wishlist,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else if (session.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(session.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 408),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.snowWhite,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.outline, width: 2),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Join ${widget.groupId}',
                              style: AppTypography.headlineMd(),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tell your Santa who you are and what you like.',
                            style: AppTypography.bodyMd(),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('Display Name', style: AppTypography.labelLg()),
                const SizedBox(height: 6),
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Mitu',
                    prefixIcon: Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.crimsonPrimary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text('City (Optional)', style: AppTypography.labelLg()),
                const SizedBox(height: 6),
                TextField(
                  controller: _cityController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Trivandrum',
                    prefixIcon: Icon(
                      Icons.location_on_outlined,
                      color: AppColors.crimsonPrimary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Private Wishlist (Optional, comma-separated)',
                  style: AppTypography.labelLg(),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _wishlistController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText:
                        'e.g. Insulated Travel Mug, Sci-Fi Book, Coffee Beans',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: session.isBusy ? null : _submit,
                    child: Text(
                      session.isBusy ? 'Joining Party…' : 'Confirm & Join Party',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelLg(color: AppColors.onGold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
