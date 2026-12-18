import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens extracted faithfully from the Secret Santa+ Stitch designs
/// and visual specification.
class AppColors {
  AppColors._();

  static const Color crimsonPrimary = Color(0xFFD32027);
  static const Color christmasRed = Color(0xFFDC2626);
  static const Color warmCream = Color(0xFFFFFBF7);
  static const Color snowWhite = Color(0xFFFFFFFF);
  static const Color warmGold = Color(0xFFF59E0B);
  static const Color onGold = Color(0xFF2A1700);
  static const Color goldContainer = Color(0xFFFFEEDE);
  static const Color onGoldContainer = Color(0xFF653E00);

  static const Color emeraldGreen = Color(0xFF10B981);
  static const Color pineGreen = Color(0xFF15803D);
  static const Color successContainer = Color(0xFFDCFCE7);
  static const Color onSuccessContainer = Color(0xFF003916);

  static const Color dangerCrimson = Color(0xFFEF4444);
  static const Color errorDark = Color(0xFFB91C1C);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF690005);

  static const Color primaryContainer = Color(0xFFFFEDEA);
  static const Color onPrimaryContainer = Color(0xFF93000B);

  static const Color outline = Color(0xFFFFDAD6);
  static const Color outlineVariant = Color(0xFFE2E8F0);

  static const Color onSurface = Color(0xFF1E293B);
  static const Color onSurfaceVariant = Color(0xFF545F73);

  static const Color winterBlue = Color(0xFF0284C7);
  static const Color darkPine = Color(0xFF132A24);
  static const Color darkPineLid = Color(0xFF1E352E);
  static const Color goldStroke = Color(0xFFD97706);
  static const Color goldHighlight = Color(0xFFFBBF24);
}

class AppTypography {
  AppTypography._();

  static TextStyle scriptHeader({Color color = Colors.white}) =>
      GoogleFonts.dancingScript(
        fontSize: 30,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle headlineLg({Color color = AppColors.onSurface}) =>
      GoogleFonts.mulish(
        fontSize: 24,
        height: 1.25,
        letterSpacing: -0.2,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle headlineMd({Color color = AppColors.onSurface}) =>
      GoogleFonts.mulish(
        fontSize: 20,
        height: 1.3,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle titleLg({Color color = AppColors.onSurface}) =>
      GoogleFonts.instrumentSans(
        fontSize: 18,
        height: 1.33,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle titleMd({Color color = AppColors.onSurface}) =>
      GoogleFonts.instrumentSans(
        fontSize: 16,
        height: 1.38,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle bodyLg({Color color = AppColors.onSurface}) =>
      GoogleFonts.instrumentSans(
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle bodyMd({Color color = AppColors.onSurfaceVariant}) =>
      GoogleFonts.instrumentSans(
        fontSize: 14,
        height: 1.43,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle labelLg({Color color = AppColors.onSurface}) =>
      GoogleFonts.instrumentSans(
        fontSize: 14,
        height: 1.29,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle labelMd({Color color = AppColors.onSurfaceVariant}) =>
      GoogleFonts.instrumentSans(
        fontSize: 12,
        height: 1.33,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle labelSm({Color color = AppColors.onSurfaceVariant}) =>
      GoogleFonts.instrumentSans(
        fontSize: 11,
        height: 1.27,
        letterSpacing: 0.3,
        fontWeight: FontWeight.w500,
        color: color,
      );

  static TextStyle monoMd({Color color = AppColors.onSurface}) =>
      GoogleFonts.splineSansMono(
        fontSize: 14,
        height: 1.29,
        fontWeight: FontWeight.w600,
        color: color,
      );
}

class AppTheme {
  AppTheme._();

  static ThemeData buildTheme() {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.warmCream,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.crimsonPrimary,
        onPrimary: Colors.white,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.onPrimaryContainer,
        secondary: AppColors.warmGold,
        onSecondary: AppColors.onGold,
        secondaryContainer: AppColors.goldContainer,
        onSecondaryContainer: AppColors.onGoldContainer,
        error: AppColors.dangerCrimson,
        onError: Colors.white,
        errorContainer: AppColors.errorContainer,
        onErrorContainer: AppColors.onErrorContainer,
        surface: AppColors.snowWhite,
        onSurface: AppColors.onSurface,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
      ),
      textTheme: TextTheme(
        headlineLarge: AppTypography.headlineLg(),
        headlineMedium: AppTypography.headlineMd(),
        titleLarge: AppTypography.titleLg(),
        titleMedium: AppTypography.titleMd(),
        bodyLarge: AppTypography.bodyLg(),
        bodyMedium: AppTypography.bodyMd(color: AppColors.onSurface),
        labelLarge: AppTypography.labelLg(),
        labelMedium: AppTypography.labelMd(),
        labelSmall: AppTypography.labelSm(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.warmCream,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.crimsonPrimary,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.dangerCrimson),
        ),
        hintStyle: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.warmGold,
          foregroundColor: AppColors.onGold,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: AppTypography.labelLg(color: AppColors.onGold),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.onSurface,
        contentTextStyle: AppTypography.bodyMd(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
