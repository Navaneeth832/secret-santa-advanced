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
  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());
  bool _codeSent = false;

  // Kids Login controllers
  final _kidsGroupController = TextEditingController();
  final _kidsNameController = TextEditingController();
  final _kidsDobController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    _kidsGroupController.dispose();
    _kidsNameController.dispose();
    _kidsDobController.dispose();
    super.dispose();
  }

  String get _otpValue => _otpControllers.map((c) => c.text).join();

  void _handleOtpChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 1) {
      // Handle paste across all 6 boxes
      for (var i = 0; i < 6; i++) {
        _otpControllers[i].text = i < digits.length ? digits[i] : '';
      }
      final nextIdx = digits.length >= 6 ? 5 : digits.length;
      _otpFocusNodes[nextIdx].requestFocus();
      return;
    }

    if (digits != value) {
      _otpControllers[index].text = digits;
      _otpControllers[index].selection =
          TextSelection.collapsed(offset: digits.length);
    }

    if (digits.isNotEmpty && index < 5) {
      _otpFocusNodes[index + 1].requestFocus();
    } else if (digits.isEmpty && index > 0) {
      _otpFocusNodes[index - 1].requestFocus();
    }
  }

  Future<void> _onResendCode() async {
    setState(() => _codeSent = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Verification code sent! (Dev mode: use 123456 or any 6 digits)'),
      ),
    );
    await Future.delayed(const Duration(seconds: 3));
    if (mounted) {
      setState(() => _codeSent = false);
    }
  }

  Future<void> _submitEmailLogin() async {
    final session = context.read<SessionProvider>();
    await session.signInWithEmail(
      email: _emailController.text,
      otpCode: _otpValue,
    );
  }

  Future<void> _submitKidsLogin() async {
    final group = _kidsGroupController.text.trim().toUpperCase();
    final name = _kidsNameController.text.trim();
    final dob = _kidsDobController.text.trim().replaceAll(' ', '');

    if (group.isEmpty || name.isEmpty || dob.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your Group Code, Full Name, and Birthday.'),
        ),
      );
      return;
    }

    final session = context.read<SessionProvider>();
    await session.signInWithKids(
      groupId: group,
      name: name,
      dob: dob,
    );
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 10, 1, 1),
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (picked != null) {
      final d = picked.day.toString().padLeft(2, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final y = picked.year.toString();
      _kidsDobController.text = '$d/$m/$y';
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
            const SantaHeader(scriptTitle: 'Welcome Back'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  children: [
                    FestiveCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SegmentedLoginToggle(
                            isKidsTab: _isKidsTab,
                            onSelect: (isKids) {
                              session.clearError();
                              setState(() => _isKidsTab = isKids);
                            },
                          ),
                          const SizedBox(height: 20),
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
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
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
          ],
        ),
      ),
    );
  }

  Widget _buildEmailForm(SessionProvider session) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sign in with Email',
          style: AppTypography.headlineMd(),
        ),
        const SizedBox(height: 4),
        Text(
          "We'll send a 6-digit code to verify your account. No passwords needed.",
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
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Verification Code',
              style: AppTypography.labelMd(),
            ),
            TextButton(
              onPressed: _onResendCode,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                _codeSent ? 'Code sent!' : 'Resend code',
                style: AppTypography.labelMd(color: AppColors.crimsonPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(6, (index) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index == 5 ? 0 : 8),
                child: SizedBox(
                  height: 48,
                  child: TextField(
                    controller: _otpControllers[index],
                    focusNode: _otpFocusNodes[index],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: AppTypography.monoMd(),
                    decoration: const InputDecoration(
                      counterText: '',
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (v) => _handleOtpChanged(index, v),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: session.isBusy ? null : _submitEmailLogin,
            child: Text(
              session.isBusy ? 'Verifying…' : 'Verify & Continue',
              style: AppTypography.labelLg(color: AppColors.onGold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKidsForm(SessionProvider session) {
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
              Text(
                'No Email Required',
                style: AppTypography.labelMd(color: AppColors.onGoldContainer),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Kids Quick Sign-In',
          style: AppTypography.headlineMd(),
        ),
        const SizedBox(height: 4),
        Text(
          'Enter your party code, exact name, and birthday to unlock your Secret Santa match.',
          style: AppTypography.bodyMd(),
        ),
        const SizedBox(height: 18),
        Text('Group Code', style: AppTypography.labelLg()),
        const SizedBox(height: 6),
        TextField(
          controller: _kidsGroupController,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.next,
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
        const SizedBox(height: 14),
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
        Text('Date of Birth', style: AppTypography.labelLg()),
        const SizedBox(height: 6),
        TextField(
          controller: _kidsDobController,
          keyboardType: TextInputType.datetime,
          style: AppTypography.monoMd(),
          decoration: InputDecoration(
            hintText: 'DD/MM/YYYY',
            hintStyle: AppTypography.bodyMd(),
            prefixIcon: const Icon(
              Icons.calendar_today_outlined,
              color: AppColors.warmGold,
              size: 20,
            ),
            suffixIcon: IconButton(
              onPressed: _pickDob,
              tooltip: 'Pick date',
              icon: const Icon(
                Icons.date_range_rounded,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: session.isBusy ? null : _submitKidsLogin,
            child: Text(
              session.isBusy ? 'Checking Family Roster…' : 'Find My Profile',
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
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: !isKidsTab
                      ? AppColors.crimsonPrimary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Email Login',
                  style: AppTypography.labelLg(
                    color: !isKidsTab ? Colors.white : AppColors.onSurfaceVariant,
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
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color:
                      isKidsTab ? AppColors.crimsonPrimary : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isKidsTab ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 18,
                      color: isKidsTab ? Colors.white : AppColors.warmGold,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Kids Login',
                      style: AppTypography.labelLg(
                        color: isKidsTab
                            ? Colors.white
                            : AppColors.onSurfaceVariant,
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
