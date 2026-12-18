import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/session_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_frame.dart';
import '../widgets/santa_header.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isKidsTab = false;

  // Email Login controllers
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  bool _codeSent = false;

  // Kids Login controllers
  final _kidsGroupController = TextEditingController();
  final _kidsNameController = TextEditingController();
  final _kidsPasskeyController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _kidsGroupController.dispose();
    _kidsNameController.dispose();
    _kidsPasskeyController.dispose();
    super.dispose();
  }

  Future<void> _sendOrResendCode() async {
    final session = context.read<SessionProvider>();
    final res = await session.sendEmailOtp(_emailController.text);
    if (!mounted) return;
    if (res != null) {
      setState(() => _codeSent = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message)),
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

  Future<void> _submitEmailLogin() async {
    final session = context.read<SessionProvider>();
    final ok = await session.verifyEmailOtp(
      email: _emailController.text,
      code: _otpController.text,
    );
    if (!mounted) return;
    if (!ok && session.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerCrimson,
          content: Text(session.errorMessage!),
        ),
      );
    }
  }

  Future<void> _submitKidsLogin() async {
    final session = context.read<SessionProvider>();
    final group = _kidsGroupController.text.trim().toUpperCase();
    final name = _kidsNameController.text.trim();
    final passkey = _kidsPasskeyController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your Exact Full Name.'),
        ),
      );
      return;
    }

    if (!RegExp(r'^\d{5}$').hasMatch(passkey)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your exact 5-digit passkey.'),
        ),
      );
      return;
    }

    if (session.kidsLoginNeedsGroupCode && group.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your Party Code to disambiguate your profile.'),
        ),
      );
      return;
    }

    await session.signInWithKids(
      groupId: group.isNotEmpty ? group : null,
      name: name,
      passkey: passkey,
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();

    return Scaffold(
      backgroundColor: AppColors.warmCream,
      body: ResponsiveFrame(
        child: Column(
          children: [
            const SantaHeader(scriptTitle: 'Welcome Back'),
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
                      FestiveCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SegmentedLoginToggle(
                              isKidsTab: _isKidsTab,
                              onSelect: (isKids) {
                                session.clearError();
                                if (!isKids) {
                                  session.resetKidsAmbiguity();
                                }
                                setState(() => _isKidsTab = isKids);
                              },
                            ),
                            const SizedBox(height: 18),
                            if (session.errorMessage != null) ...[
                              _ErrorBanner(message: session.errorMessage!),
                              const SizedBox(height: 16),
                            ],
                            if (!_isKidsTab)
                              _buildEmailForm(session)
                            else
                              _buildKidsForm(session),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          _isKidsTab
                              ? "Verified directly against your group's family roster."
                              : "Protected by passwordless verification. Even organizers can't see your match.",
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMd(),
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

  Widget _buildEmailForm(SessionProvider session) {
    final pending = session.pendingSendResult;
    final expectedDigits = pending?.expectedDigits;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Sign in with Email',
            style: AppTypography.headlineMd(),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "We'll email a one-time code to verify your account. No passwords needed.",
          style: AppTypography.bodyMd(),
        ),
        const SizedBox(height: 18),
        Text('Email Address', style: AppTypography.labelLg()),
        const SizedBox(height: 6),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            hintText: 'you@example.com',
            prefixIcon: Icon(
              Icons.mail_outline_rounded,
              color: AppColors.crimsonPrimary,
              size: 20,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: session.isBusy ? null : _sendOrResendCode,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.crimsonPrimary,
              side: const BorderSide(
                color: AppColors.crimsonPrimary,
                width: 1.5,
              ),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.send_rounded, size: 17),
            label: Text(
              _codeSent ? 'Code Sent — Send Again' : 'Send Code',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelLg(color: AppColors.crimsonPrimary),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                expectedDigits != null
                    ? 'Verification Code ($expectedDigits digits)'
                    : 'Verification Code (6–8 digits)',
                style: AppTypography.labelMd(),
              ),
              TextButton(
                onPressed: session.isBusy ? null : _sendOrResendCode,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Resend code',
                  style: AppTypography.labelMd(color: AppColors.crimsonPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 8,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: AppTypography.monoMd().copyWith(
            fontSize: 20,
            letterSpacing: 6,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: expectedDigits == 8
                ? '8-digit code'
                : expectedDigits == 6
                    ? '6-digit code'
                    : 'Enter 6–8 digit code',
            hintStyle: AppTypography.bodyMd(),
            prefixIcon: const Icon(
              Icons.pin_outlined,
              color: AppColors.warmGold,
              size: 20,
            ),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: session.isBusy ? null : _submitEmailLogin,
            child: Text(
              session.isBusy ? 'Verifying…' : 'Verify & Continue',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelLg(color: AppColors.onGold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKidsForm(SessionProvider session) {
    final showPartyCodeField = session.kidsLoginNeedsGroupCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.goldContainer,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 14,
                color: AppColors.onGoldContainer,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'No Email Required',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMd(color: AppColors.onGoldContainer),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Kids Quick Sign-In',
            style: AppTypography.headlineMd(),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Enter your exact name and 5-digit passkey to unlock your Secret Santa match.',
          style: AppTypography.bodyMd(),
        ),
        const SizedBox(height: 18),
        Text('Exact Full Name', style: AppTypography.labelLg()),
        const SizedBox(height: 6),
        TextField(
          controller: _kidsNameController,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            hintText: 'e.g. Kunjava',
            prefixIcon: Icon(
              Icons.person_outline_rounded,
              color: AppColors.crimsonPrimary,
              size: 20,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text('5-Digit Passkey', style: AppTypography.labelLg()),
        const SizedBox(height: 6),
        TextField(
          controller: _kidsPasskeyController,
          keyboardType: TextInputType.number,
          maxLength: 5,
          textInputAction:
              showPartyCodeField ? TextInputAction.next : TextInputAction.done,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: AppTypography.monoMd().copyWith(
            fontSize: 18,
            letterSpacing: 4,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: 'e.g. 48291',
            hintStyle: AppTypography.bodyMd(),
            prefixIcon: const Icon(
              Icons.key_outlined,
              color: AppColors.warmGold,
              size: 20,
            ),
          ),
        ),
        if (showPartyCodeField) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.goldContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: AppColors.onGoldContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Multiple profiles matched. Enter your Party Code to finish signing in.',
                    style: AppTypography.bodyMd(
                      color: AppColors.onGoldContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text('Party Code', style: AppTypography.labelLg()),
          const SizedBox(height: 6),
          TextField(
            controller: _kidsGroupController,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            style: AppTypography.monoMd(),
            decoration: const InputDecoration(
              hintText: 'e.g. SANTA-26',
              prefixIcon: Icon(
                Icons.confirmation_number_outlined,
                color: AppColors.crimsonPrimary,
                size: 20,
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: session.isBusy ? null : _submitKidsLogin,
            child: Text(
              session.isBusy ? 'Checking Family Roster…' : 'Find My Profile',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelLg(color: AppColors.onGold),
            ),
          ),
        ),
      ],
    );
  }
}

class _SegmentedLoginToggle extends StatelessWidget {
  final bool isKidsTab;
  final ValueChanged<bool> onSelect;

  const _SegmentedLoginToggle({
    required this.isKidsTab,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.warmCream,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => onSelect(false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                decoration: BoxDecoration(
                  color: !isKidsTab
                      ? AppColors.crimsonPrimary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Email Login',
                    maxLines: 1,
                    style: AppTypography.labelLg(
                      color:
                          !isKidsTab ? Colors.white : AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: GestureDetector(
              onTap: () => onSelect(true),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                decoration: BoxDecoration(
                  color:
                      isKidsTab ? AppColors.crimsonPrimary : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isKidsTab ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 18,
                      color: isKidsTab ? Colors.white : AppColors.warmGold,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Kids Login',
                          maxLines: 1,
                          style: AppTypography.labelLg(
                            color: isKidsTab
                                ? Colors.white
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.dangerCrimson),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppColors.dangerCrimson,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodyMd(color: AppColors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
