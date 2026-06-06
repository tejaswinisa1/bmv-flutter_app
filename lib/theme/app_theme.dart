import 'package:flutter/material.dart';

// ── Colour Palette ────────────────────────────────────────────────────────────

class AppColors {
  AppColors._();

  // Primary — trustworthy teal
  static const Color primary       = Color(0xFF1A6B72);
  static const Color primaryLight  = Color(0xFF2A8F98);
  static const Color primaryDark   = Color(0xFF0E4A50);
  static const Color primarySurface = Color(0xFFE8F5F6);

  // Secondary — warm saffron (Indian touch)
  static const Color secondary      = Color(0xFFE87C2B);
  static const Color secondaryLight = Color(0xFFFFF3E8);

  // Status
  static const Color safe        = Color(0xFF2E9E5B);
  static const Color safeLight   = Color(0xFFE8F7EE);
  static const Color warning     = Color(0xFFE8952B);
  static const Color warningLight = Color(0xFFFFF5E6);
  static const Color danger      = Color(0xFFD94040);
  static const Color dangerLight = Color(0xFFFFEBEB);
  static const Color info        = Color(0xFF3B82C4);
  static const Color infoLight   = Color(0xFFEBF3FC);

  // Light neutrals
  static const Color background    = Color(0xFFF5F7FA);
  static const Color surface       = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF0F4F8);
  static const Color divider       = Color(0xFFE2E8EE);
  static const Color textPrimary   = Color(0xFF1A2332);
  static const Color textSecondary = Color(0xFF5A6A7A);
  static const Color textTertiary  = Color(0xFF8A9AAA);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Dark mode neutrals
  static const Color darkBackground    = Color(0xFF0F1117);
  static const Color darkSurface       = Color(0xFF1C1C1E);
  static const Color darkSurfaceVariant = Color(0xFF2C2C2E);
  static const Color darkDivider       = Color(0xFF38383A);
  static const Color darkTextPrimary   = Color(0xFFF2F2F7);
  static const Color darkTextSecondary = Color(0xFF98989F);
  static const Color darkTextTertiary  = Color(0xFF636366);

  // Category colours
  static const Color categoryIdentity  = Color(0xFF5B6AF0);
  static const Color categoryFinance   = Color(0xFF2E9E5B);
  static const Color categoryInsurance = Color(0xFF3B82C4);
  static const Color categoryMedical   = Color(0xFFD94040);
  static const Color categoryEducation = Color(0xFFE8952B);
  static const Color categoryProperty  = Color(0xFF8B5CF6);
  static const Color categoryBills     = Color(0xFF0EA5E9);
  static const Color categoryLegal     = Color(0xFF64748B);
}

// ── Text Styles ───────────────────────────────────────────────────────────────

class AppTextStyles {
  AppTextStyles._();

  static const String fontFamily = 'Roboto';

  static const TextStyle displayLarge  = TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.2);
  static const TextStyle displayMedium = TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.3, height: 1.3);
  static const TextStyle headlineLarge = TextStyle(fontSize: 20, fontWeight: FontWeight.w600, height: 1.4);
  static const TextStyle headlineMedium= TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.4);
  static const TextStyle titleLarge    = TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.5);
  static const TextStyle titleMedium   = TextStyle(fontSize: 15, fontWeight: FontWeight.w500, height: 1.5);
  static const TextStyle bodyLarge     = TextStyle(fontSize: 15, fontWeight: FontWeight.w400, height: 1.6);
  static const TextStyle bodyMedium    = TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.6);
  static const TextStyle bodySmall     = TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.5);
  static const TextStyle labelLarge    = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.1);
  static const TextStyle labelMedium   = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.2);
  static const TextStyle labelSmall    = TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.3);
}

// ── Spacing / Radius ──────────────────────────────────────────────────────────

class AppSpacing {
  AppSpacing._();
  static const double xs  = 4;
  static const double sm  = 8;
  static const double md  = 16;
  static const double lg  = 24;
  static const double xl  = 32;
  static const double xxl = 48;
}

class AppRadius {
  AppRadius._();
  static const double sm   = 8;
  static const double md   = 12;
  static const double lg   = 16;
  static const double xl   = 24;
  static const double full = 100;
}

// ── Theme ─────────────────────────────────────────────────────────────────────

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _buildTheme(Brightness.light);
  static ThemeData get darkTheme  => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = isDark
        ? const ColorScheme.dark(
            primary:       AppColors.primary,
            onPrimary:     AppColors.textOnPrimary,
            secondary:     AppColors.secondary,
            onSecondary:   AppColors.textOnPrimary,
            surface:       AppColors.darkSurface,
            onSurface:     AppColors.darkTextPrimary,
            error:         AppColors.danger,
            onError:       AppColors.textOnPrimary,
            surfaceContainerHighest: AppColors.darkSurfaceVariant,
          )
        : const ColorScheme.light(
            primary:       AppColors.primary,
            onPrimary:     AppColors.textOnPrimary,
            secondary:     AppColors.secondary,
            onSecondary:   AppColors.textOnPrimary,
            surface:       AppColors.surface,
            onSurface:     AppColors.textPrimary,
            error:         AppColors.danger,
            onError:       AppColors.textOnPrimary,
            surfaceContainerHighest: AppColors.surfaceVariant,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor:
          isDark ? AppColors.darkBackground : AppColors.background,
      fontFamily: AppTextStyles.fontFamily,

      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
        foregroundColor: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: AppTextStyles.headlineMedium.copyWith(
          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        ),
      ),

      cardTheme: CardThemeData(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(
            color: isDark ? AppColors.darkDivider : AppColors.divider,
          ),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg)),
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(
              color: isDark ? AppColors.darkDivider : AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: AppTextStyles.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextTertiary : AppColors.textTertiary),
        labelStyle: AppTextStyles.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
      ),

      chipTheme: ChipThemeData(
        backgroundColor:
            isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
        selectedColor: AppColors.primarySurface,
        labelStyle: AppTextStyles.labelMedium,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.full)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),

      dividerTheme: DividerThemeData(
        color: isDark ? AppColors.darkDivider : AppColors.divider,
        thickness: 1,
        space: 0,
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            isDark ? AppColors.darkSurface : AppColors.textPrimary,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : Colors.white),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.primary
                : Colors.grey),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.primary.withValues(alpha: 0.4)
                : Colors.grey.withValues(alpha: 0.3)),
      ),

      textTheme: TextTheme(
        displayLarge:  AppTextStyles.displayLarge.copyWith(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
        displayMedium: AppTextStyles.displayMedium.copyWith(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
        headlineLarge: AppTextStyles.headlineLarge.copyWith(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
        headlineMedium:AppTextStyles.headlineMedium.copyWith(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
        titleLarge:    AppTextStyles.titleLarge.copyWith(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
        titleMedium:   AppTextStyles.titleMedium.copyWith(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
        bodyLarge:     AppTextStyles.bodyLarge.copyWith(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
        bodyMedium:    AppTextStyles.bodyMedium.copyWith(color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
        bodySmall:     AppTextStyles.bodySmall.copyWith(color: isDark ? AppColors.darkTextTertiary : AppColors.textTertiary),
        labelLarge:    AppTextStyles.labelLarge.copyWith(color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
        labelMedium:   AppTextStyles.labelMedium.copyWith(color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
        labelSmall:    AppTextStyles.labelSmall.copyWith(color: isDark ? AppColors.darkTextTertiary : AppColors.textTertiary),
      ),
    );
  }
}
