import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:grimoji/game/theme/palette.dart';

class AppTheme {
  static ThemeData buildTheme(Palette palette, double scale) {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: palette.midnight,

      colorScheme: ColorScheme.dark(
        primary: palette.slate,
        secondary: palette.mist,
        tertiary: palette.dusk,
        surface: palette.midnight,
        surfaceContainer: palette.twilight,
        error: palette.crimson,
        onPrimary: palette.trueWhite,
        onSurface: palette.moonlight,
        onSurfaceVariant: palette.moonlightSoft,
      ),

      textTheme: TextTheme(
        titleSmall: GoogleFonts.eagleLake(
          fontSize: 10 * scale,
          color: palette.mist,
          height: 1,
        ),
        titleMedium: GoogleFonts.eagleLake(
          fontSize: 16 * scale,
          color: palette.mist,
          height: 1,
        ),
        displayMedium: GoogleFonts.eagleLake(
          fontSize: 32 * scale,
          color: palette.mist,
          height: 1,
        ),
        displayLarge: GoogleFonts.eagleLake(
          fontSize: 65 * scale,
          color: palette.mist,
          height: 1,
        ),
        headlineMedium: GoogleFonts.eagleLake(
          fontSize: 28 * scale,
          color: palette.moonlight,
          fontWeight: FontWeight.bold,
        ),
        headlineLarge: GoogleFonts.eagleLake(
          fontSize: 32 * scale,
          color: palette.moonlight,
          fontWeight: FontWeight.bold,
        ),
        bodyLarge: GoogleFonts.caudex(
          fontSize: 20 * scale,
          color: palette.moonlightSoft,
        ),
        bodyMedium: GoogleFonts.caudex(
          fontSize: 16 * scale,
          color: palette.moonlightSoft,
        ),
        bodySmall: GoogleFonts.caudex(
          fontSize: 12 * scale,
          color: palette.moonlightSoft,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbIcon: WidgetStateProperty.resolveWith<Icon?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) {
            return const Icon(Icons.close);
          }
          return null;
        }),
        thumbColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.selected)) {
            return palette.moonlight;
          }
          if (states.contains(WidgetState.disabled)) {
            return palette.dusk;
          }
          return palette.slate;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.selected)) {
            return palette.moonlight;
          }
          if (states.contains(WidgetState.disabled)) {
            return palette.dusk;
          }
          return palette.slate;
        }),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: GoogleFonts.eagleLake(
            fontWeight: FontWeight.bold,
            fontSize: 20 * scale,
          ),
        ),
      ),
    );
  }
}
