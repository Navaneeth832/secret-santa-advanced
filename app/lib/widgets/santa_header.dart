import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class SantaHeader extends StatefulWidget {
  final String scriptTitle;
  final String? groupCode;
  final VoidCallback? onSignOutTap;
  final VoidCallback? onBackTap;
  final Widget? trailingAction;

  const SantaHeader({
    super.key,
    required this.scriptTitle,
    this.groupCode,
    this.onSignOutTap,
    this.onBackTap,
    this.trailingAction,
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
      padding: EdgeInsets.fromLTRB(16, topPadding + 14, 16, 16),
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
              if (widget.onBackTap != null) ...[
                IconButton(
                  onPressed: widget.onBackTap,
                  tooltip: 'Back to Dashboard',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Container(
                width: 40,
                height: 40,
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
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Secret Santa+',
                    maxLines: 1,
                    style: AppTypography.headlineMd(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                fit: FlexFit.loose,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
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
                        size: 14,
                        color: AppColors.crimsonPrimary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Zero-Leak Mode',
                            maxLines: 1,
                            style: AppTypography.labelMd(
                              color: AppColors.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.trailingAction != null) ...[
                const SizedBox(width: 2),
                widget.trailingAction!,
              ] else if (widget.onSignOutTap != null) ...[
                const SizedBox(width: 2),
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
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                widget.scriptTitle,
                style: AppTypography.scriptHeader(color: Colors.white),
                maxLines: 1,
              ),
            ),
          ),
          if (widget.groupCode != null && widget.groupCode!.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Code: ${widget.groupCode}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.monoMd(color: Colors.white),
                  ),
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
            ),
          ],
        ],
      ),
    );
  }
}
