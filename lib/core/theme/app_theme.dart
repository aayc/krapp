import 'package:flutter/material.dart';

import '../../data/models/user_profile.dart';

/// Pastel theme flavor, chosen by the user's gender at onboarding
/// (see docs/DECISIONS.md, ADR-0012):
///  - female     → pastel pink
///  - male       → pastel blue
///  - non-binary → pastel orange
enum ThemeFlavor { pink, blue, orange }

ThemeFlavor flavorForGender(Gender? gender) {
  switch (gender) {
    case Gender.female:
      return ThemeFlavor.pink;
    case Gender.male:
      return ThemeFlavor.blue;
    case Gender.nonbinary:
      return ThemeFlavor.orange;
    case null:
      return ThemeFlavor.pink; // Brand default before onboarding.
  }
}

/// Central theme for Krapp.
///
/// Design goals (see docs/DECISIONS.md, ADR-0009 + ADR-0012):
///  - Cute, soft, friendly: pastel brand color (pink/blue/orange by profile)
///    with lavender + mint accents, big rounded corners, pill buttons.
///  - Lato everywhere for warm, rounded, highly legible type.
///  - Material 3, tuned to feel light and playful. Full light + dark support.
class AppTheme {
  AppTheme._();

  /// Generous, rounded feel used across the app.
  static const double radius = 22;

  static ThemeData light([ThemeFlavor flavor = ThemeFlavor.pink]) =>
      _build(Brightness.light, flavor);
  static ThemeData dark([ThemeFlavor flavor = ThemeFlavor.pink]) =>
      _build(Brightness.dark, flavor);

  // --- Shared pastel accents (complement all three brand colors) -------------
  static const Color _lavender = Color(0xFF9B87F5);
  static const Color _lavenderSoft = Color(0xFFE9E2FF);
  static const Color _mint = Color(0xFF39C7BE);
  static const Color _mintSoft = Color(0xFFC8F5F0);

  /// Swatch used by the profile screen to preview each flavor.
  static Color flavorPreview(ThemeFlavor flavor) =>
      _palette(Brightness.light, flavor).primary;

  static _Palette _palette(Brightness brightness, ThemeFlavor flavor) {
    final isLight = brightness == Brightness.light;
    switch (flavor) {
      case ThemeFlavor.pink:
        return isLight
            ? const _Palette(
                primary: Color(0xFFFF5C9E),
                onPrimary: Colors.white,
                primaryContainer: Color(0xFFFFD6E8),
                onPrimaryContainer: Color(0xFF6A0033),
                surface: Color(0xFFFFF8FC),
                onSurface: Color(0xFF3C2A38),
                lowest: Colors.white,
                low: Color(0xFFFFF1F8),
                container: Color(0xFFFCE9F2),
                high: Color(0xFFF9E1EC),
                highest: Color(0xFFF5D9E7),
                onSurfaceVariant: Color(0xFF8A6E7E),
                outline: Color(0xFFE0B9CE),
                outlineVariant: Color(0xFFF0D6E3),
              )
            : const _Palette(
                primary: Color(0xFFFFB0D0),
                onPrimary: Color(0xFF5A0033),
                primaryContainer: Color(0xFF8A2960),
                onPrimaryContainer: Color(0xFFFFD6E8),
                surface: Color(0xFF241C22),
                onSurface: Color(0xFFF3E3EC),
                lowest: Color(0xFF1C151A),
                low: Color(0xFF2A2027),
                container: Color(0xFF31262E),
                high: Color(0xFF3B2F37),
                highest: Color(0xFF463843),
                onSurfaceVariant: Color(0xFFD9BECD),
                outline: Color(0xFF6E5560),
                outlineVariant: Color(0xFF4A3A43),
              );
      case ThemeFlavor.blue:
        return isLight
            ? const _Palette(
                primary: Color(0xFF4FA3F7),
                onPrimary: Colors.white,
                primaryContainer: Color(0xFFD4E7FF),
                onPrimaryContainer: Color(0xFF063062),
                surface: Color(0xFFF7FAFF),
                onSurface: Color(0xFF26313E),
                lowest: Colors.white,
                low: Color(0xFFEEF5FF),
                container: Color(0xFFE4EFFC),
                high: Color(0xFFDAE8F9),
                highest: Color(0xFFD0E1F5),
                onSurfaceVariant: Color(0xFF6E7F8F),
                outline: Color(0xFFB4CBE2),
                outlineVariant: Color(0xFFD5E3F1),
              )
            : const _Palette(
                primary: Color(0xFFA9CEFF),
                onPrimary: Color(0xFF002F60),
                primaryContainer: Color(0xFF2A5286),
                onPrimaryContainer: Color(0xFFD4E7FF),
                surface: Color(0xFF1B2027),
                onSurface: Color(0xFFE3EAF3),
                lowest: Color(0xFF141920),
                low: Color(0xFF202730),
                container: Color(0xFF262F39),
                high: Color(0xFF2F3944),
                highest: Color(0xFF384450),
                onSurfaceVariant: Color(0xFFBECBD9),
                outline: Color(0xFF55636E),
                outlineVariant: Color(0xFF3A4653),
              );
      case ThemeFlavor.orange:
        return isLight
            ? const _Palette(
                primary: Color(0xFFFF9142),
                onPrimary: Colors.white,
                primaryContainer: Color(0xFFFFE1CC),
                onPrimaryContainer: Color(0xFF5F2A00),
                surface: Color(0xFFFFFAF5),
                onSurface: Color(0xFF3C2E24),
                lowest: Colors.white,
                low: Color(0xFFFFF3E8),
                container: Color(0xFFFCEBDB),
                high: Color(0xFFF9E2CE),
                highest: Color(0xFFF5D9C1),
                onSurfaceVariant: Color(0xFF8A7566),
                outline: Color(0xFFE0C2A8),
                outlineVariant: Color(0xFFF0DCC9),
              )
            : const _Palette(
                primary: Color(0xFFFFC08A),
                onPrimary: Color(0xFF4F2500),
                primaryContainer: Color(0xFF8A4E1E),
                onPrimaryContainer: Color(0xFFFFE1CC),
                surface: Color(0xFF241E19),
                onSurface: Color(0xFFF3E8DF),
                lowest: Color(0xFF1C1712),
                low: Color(0xFF2A231D),
                container: Color(0xFF312922),
                high: Color(0xFF3B322A),
                highest: Color(0xFF463C32),
                onSurfaceVariant: Color(0xFFD9C6B6),
                outline: Color(0xFF6E5D4E),
                outlineVariant: Color(0xFF4A3F35),
              );
    }
  }

  static ThemeData _build(Brightness brightness, ThemeFlavor flavor) {
    final isLight = brightness == Brightness.light;
    final p = _palette(brightness, flavor);

    // Seeded scheme gives sane defaults for the roles we don't hand-tune.
    final seeded = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: brightness,
    );

    final scheme = seeded.copyWith(
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primaryContainer,
      onPrimaryContainer: p.onPrimaryContainer,
      secondary: isLight ? _lavender : const Color(0xFFCBBEFF),
      onSecondary: isLight ? Colors.white : const Color(0xFF2C1A66),
      secondaryContainer:
          isLight ? _lavenderSoft : const Color(0xFF4B3A86),
      onSecondaryContainer:
          isLight ? const Color(0xFF2C1A66) : _lavenderSoft,
      tertiary: isLight ? _mint : const Color(0xFF7FE3DB),
      onTertiary: isLight ? Colors.white : const Color(0xFF00332F),
      tertiaryContainer: isLight ? _mintSoft : const Color(0xFF1B5F5A),
      onTertiaryContainer: isLight ? const Color(0xFF00504B) : _mintSoft,
      surface: p.surface,
      onSurface: p.onSurface,
      surfaceContainerLowest: p.lowest,
      surfaceContainerLow: p.low,
      surfaceContainer: p.container,
      surfaceContainerHigh: p.high,
      surfaceContainerHighest: p.highest,
      onSurfaceVariant: p.onSurfaceVariant,
      outline: p.outline,
      outlineVariant: p.outlineVariant,
    );

    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: 'Lato',
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: InkSparkle.splashFactory,
    );

    // A pill for buttons, soft rounding for containers.
    const pill = StadiumBorder();
    final softBorder = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: softBorder,
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: pill,
          elevation: 0,
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.1,
            fontFamily: 'Lato',
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: pill,
          side: BorderSide(color: scheme.outline, width: 1.5),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFamily: 'Lato',
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: pill,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontFamily: 'Lato',
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        showCheckmark: false,
        labelStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
          fontFamily: 'Lato',
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        showDragHandle: true,
        dragHandleColor: scheme.primary.withValues(alpha: 0.35),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.6),
        thickness: 1,
        space: 1,
      ),
    );
  }
}

/// Hand-tuned color roles for one flavor + brightness. Roles not listed here
/// fall back to the seeded scheme.
class _Palette {
  const _Palette({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.surface,
    required this.onSurface,
    required this.lowest,
    required this.low,
    required this.container,
    required this.high,
    required this.highest,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color surface;
  final Color onSurface;
  final Color lowest;
  final Color low;
  final Color container;
  final Color high;
  final Color highest;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
}
