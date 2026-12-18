import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Centers the mobile-first layout at max 448px on desktop/web screens
/// while occupying full width on phones.
class ResponsiveFrame extends StatelessWidget {
  final Widget child;

  const ResponsiveFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.warmCream,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 448),
          child: child,
        ),
      ),
    );
  }
}

/// Reusable pure white rounded-2xl card with soft rose-cream border.
class FestiveCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color backgroundColor;
  final double borderRadius;

  const FestiveCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderColor = AppColors.outline,
    this.backgroundColor = AppColors.snowWhite,
    this.borderRadius = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: child,
    );
  }
}
