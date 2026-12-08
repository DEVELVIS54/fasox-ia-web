import 'package:flutter/material.dart';

/// Couleurs de l'app mobile finale (AndroidStudioProjects/fX) : drapeau burkinabè + noir.
class AppColors {
  static const noir = Color(0xFF0A0A0A);
  static const rouge = Color(0xFFEF2B2D);
  static const vert = Color(0xFF009A44);
  static const or = Color(0xFFFCD116);
  static const blanc = Color(0xFFFFFFFF);

  // Sombre
  static const darkBg = Color(0xFF1C1C1C);
  static const darkCard = Color(0xFF262626);
  static const darkInput = Color(0xFF2A2A2A);
  static const darkDivider = Color(0xFF2E2E2E);
  // Clair
  static const lightBg = Color(0xFFFFFFFF);
  static const lightCard = Color(0xFFF2F2F2);
  static const lightInput = Color(0xFFEEEEEE);
  static const lightDivider = Color(0xFFE0E0E0);
}

/// Raccourcis de couleurs selon le thème courant.
class Fx {
  final bool sombre;
  const Fx._(this.sombre);
  static Fx of(BuildContext c) => Fx._(Theme.of(c).brightness == Brightness.dark);

  Color get fond => sombre ? AppColors.darkBg : AppColors.lightBg;
  Color get carte => sombre ? AppColors.darkCard : AppColors.lightCard;
  Color get bulle => sombre ? AppColors.darkInput : AppColors.lightInput;
  Color get ligne => sombre ? AppColors.darkDivider : AppColors.lightDivider;
  /// Or lisible : vif sur fond sombre, plus foncé sur fond blanc (contraste).
  Color get accent => sombre ? AppColors.or : const Color(0xFF9A7B00);
  Color get texte => sombre ? Colors.white : AppColors.noir;
  Color get texteDoux => sombre ? Colors.white70 : Colors.black87;
  Color get attenue => sombre ? Colors.white38 : Colors.black38;
  Color get icone => sombre ? Colors.white54 : Colors.black54;
  Color get bord => sombre
      ? Colors.white.withValues(alpha: 0.12)
      : Colors.black.withValues(alpha: 0.12);
  /// Bouton principal : or sur noir en sombre, noir/or en clair (comme le mobile).
  Color get boutonFond => sombre ? AppColors.or : AppColors.noir;
  Color get boutonTexte => sombre ? AppColors.noir : AppColors.or;
}

class AppTheme {
  static ThemeData _base(Brightness b) {
    final sombre = b == Brightness.dark;
    final fond = sombre ? AppColors.darkBg : AppColors.lightBg;
    final carte = sombre ? AppColors.darkCard : AppColors.lightCard;
    final texte = sombre ? Colors.white : AppColors.noir;
    final ligne = sombre ? AppColors.darkDivider : AppColors.lightDivider;
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: fond,
      canvasColor: fond,
      cardColor: carte,
      dividerColor: ligne,
      colorScheme: sombre
          ? const ColorScheme.dark(
              primary: AppColors.or,
              onPrimary: AppColors.noir,
              secondary: AppColors.or,
              surface: AppColors.darkBg,
              surfaceContainerHigh: AppColors.darkCard,
              error: AppColors.rouge)
          : const ColorScheme.light(
              primary: AppColors.noir,
              onPrimary: AppColors.or,
              secondary: AppColors.or,
              surface: AppColors.lightBg,
              surfaceContainerHigh: AppColors.lightCard,
              error: AppColors.rouge),
      textSelectionTheme: const TextSelectionThemeData(
          cursorColor: AppColors.or, selectionColor: Color(0x55FCD116)),
      dividerTheme: DividerThemeData(color: ligne, thickness: .5, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: fond,
        surfaceTintColor: fond,
        foregroundColor: texte,
        elevation: 0,
        centerTitle: true,
        titleTextStyle:
            TextStyle(color: texte, fontSize: 16, fontWeight: FontWeight.w600),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: carte,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.or, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.rouge, width: 1),
        ),
        floatingLabelStyle: TextStyle(color: sombre ? AppColors.or : AppColors.noir),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: sombre ? AppColors.or : AppColors.noir,
          foregroundColor: sombre ? AppColors.noir : AppColors.or,
          disabledBackgroundColor: carte,
          elevation: 0,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: texte,
          minimumSize: const Size(0, 46),
          side: BorderSide(color: ligne),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: sombre ? AppColors.or : AppColors.noir)),
      dialogTheme: DialogThemeData(
        backgroundColor: fond,
        surfaceTintColor: fond,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: carte,
        surfaceTintColor: carte,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      drawerTheme: DrawerThemeData(backgroundColor: fond, surfaceTintColor: fond),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.or),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.noir,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      tooltipTheme:
          const TooltipThemeData(waitDuration: Duration(milliseconds: 400)),
    );
  }

  static ThemeData get dark => _base(Brightness.dark);
  static ThemeData get light => _base(Brightness.light);
}
