import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class SantaHeader extends StatefulWidget {
  final String scriptTitle;
  final String? groupCode;
  final VoidCallback? onSignOutTap;

  const SantaHeader({
    super.key,
    required this.scriptTitle,
    this.groupCode,
    this.onSignOutTap,
  });

  @override
  State<SantaHeader> createState() => _SantaHeaderState();
}

class _SantaHeaderState extends State<SantaHeader> {
  bool _copied = false;

  Future<void> _copyInviteCode() async {
    final code = widget.groupCode;
    if (code == null || code.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Invite code $code copied to clipboard!')),
    );
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() => _copied = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPadding + 18, 20, 20),
      decoration: const BoxDecoration(
        color: AppColors.crimsonPrimary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        border: Border(
          bottom: BorderSide(color: AppColors.warmGold, width: 2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.snowWhite,
                        border: Border.all(color: AppColors.warmGold, width: 2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'assets/images/santa_avatar.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.card_giftcard,
                          color: AppColors.crimsonPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Secret Santa+',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineMd(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                fit: FlexFit.loose,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 15,
                              color: AppColors.crimsonPrimary,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Zero-Leak Mode',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelMd(
                                  color: AppColors.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (widget.onSignOutTap != null) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: widget.onSignOutTap,
                        tooltip: 'Sign out',
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.scriptTitle,
            style: AppTypography.scriptHeader(color: Colors.white),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (widget.groupCode != null && widget.groupCode!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Code: ${widget.groupCode}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.monoMd(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: AppColors.warmGold,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: _copyInviteCode,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _copied ? Icons.check_rounded : Icons.copy_rounded,
                            size: 14,
                            color: AppColors.onGold,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _copied ? 'Code Copied!' : 'Copy Invite Code',
                            style: AppTypography.labelMd(
                              color: AppColors.onGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
