import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// The dark every photo and clip melts into, in both modes.
const heroDark = Color(0xFF0D0B0A);

/// Tekto design tokens (2026-12-28): warm near-black surfaces and one accent, copper, for the main
/// action, selection and progress: the warm skin tones of the photos against their dark gym. Pale
/// gold is only for achievements and weak spots. Read them with `context.c`, so every colour follows
/// light and dark mode.
@immutable
class TekColors extends ThemeExtension<TekColors> {
  const TekColors({
    required this.bg,
    required this.group,
    required this.fill,
    required this.sep,
    required this.text,
    required this.text2,
    required this.tint,
    required this.on,
    required this.good,
    required this.bad,
    required this.soft,
    required this.goodSoft,
    required this.bar,
    required this.warm,
    required this.plate,
    required this.slab,
    required this.steel,
    required this.steel2,
    required this.track,
    required this.heat,
    required this.body,
    required this.bodyBase,
    required this.bodyLine,
  });

  /// Screen background; grouped lists and cards; inputs and tracks; hairlines.
  final Color bg, group, fill, sep;

  /// Primary and secondary text (both at least 4.5:1 on [bg] and [group]).
  final Color text, text2;

  /// Main action, selection and progress; text on it.
  final Color tint, on;

  /// Improvement; error and destructive actions.
  final Color good, bad;

  /// Selected card; positive card; floating bars.
  final Color soft, goodSoft, bar;

  /// Achievements and weak spots only.
  final Color warm;

  /// Milestone plates and target bands; quiet highlight (own chat bubble).
  final Color plate, slab;

  /// Barbell plates, heavy and light; empty tracks.
  final Color steel, steel2, track;

  /// Heatmap, three levels.
  final List<Color> heat;

  /// Body figure: four muscle levels, the silhouette and its outlines.
  final List<Color> body;
  final Color bodyBase, bodyLine;

  static const dark = TekColors(
    bg: Color(0xFF0D0B0A),
    group: Color(0xFF1B1816),
    fill: Color(0xFF2B2623),
    sep: Color(0xFF38322E),
    text: Color(0xFFF9F4EE),
    text2: Color(0xFFB5ABA2),
    tint: Color(0xFFF2A274),
    on: Color(0xFF21120A),
    good: Color(0xFF8FDDB4),
    bad: Color(0xFFFF9A8F),
    soft: Color(0xFF38251A),
    goodSoft: Color(0xFF1A2B22),
    bar: Color(0xD91E1A18),
    warm: Color(0xFFE9D3A2),
    plate: Color(0xFF3E3834),
    slab: Color(0xFF27221F),
    steel: Color(0xFFDAD4CE),
    steel2: Color(0xFF978E87),
    track: Color(0xFF403935),
    heat: [Color(0xFF5F412F), Color(0xFFA97150), Color(0xFFF2A274)],
    body: [Color(0xFF403935), Color(0xFF75503A), Color(0xFFB47A57), Color(0xFFF2A274)],
    bodyBase: Color(0xFF2D2825),
    bodyLine: Color(0xFF0D0B0A),
  );

  /// Light mode: deep copper, dark enough to read as text on white.
  static const light = TekColors(
    bg: Color(0xFFF8F4EF),
    group: Color(0xFFFFFFFF),
    fill: Color(0xFFECE6DF),
    sep: Color(0xFFE3DCD4),
    text: Color(0xFF1B1613),
    text2: Color(0xFF655A51),
    tint: Color(0xFF94461C),
    on: Color(0xFFFFFFFF),
    good: Color(0xFF12694A),
    bad: Color(0xFFB32D2D),
    soft: Color(0xFFFBE3D3),
    goodSoft: Color(0xFFDDF3EA),
    bar: Color(0xE6FFFFFF),
    warm: Color(0xFF7D612A),
    plate: Color(0xFFE0D9D1),
    slab: Color(0xFFECE6DF),
    steel: Color(0xFF433C37),
    steel2: Color(0xFF82786F),
    track: Color(0xFFD2C9C0),
    heat: [Color(0xFFF0C7AC), Color(0xFFCB804F), Color(0xFF863D16)],
    body: [Color(0xFFD2C9C0), Color(0xFFE5B08D), Color(0xFFC0713F), Color(0xFF863D16)],
    bodyBase: Color(0xFFE0D9D1),
    bodyLine: Color(0xFFF8F4EF),
  );

  /// The dark hero cards and photo cards: the same in light and dark mode.
  static const hero = TekColors(
    bg: Color(0xFF1E1A18),
    group: Color(0xFF1E1A18),
    fill: Color(0xFF342E2A),
    sep: Color(0x33FFFFFF),
    text: Color(0xFFF9F4EE),
    text2: Color(0xFFCAC1B9),
    tint: Color(0xFFF2A274),
    on: Color(0xFF21120A),
    good: Color(0xFF8FDDB4),
    bad: Color(0xFFFF9A8F),
    soft: Color(0xFF402B1F),
    goodSoft: Color(0xFF1A2B22),
    bar: Color(0xD91E1A18),
    warm: Color(0xFFE9D3A2),
    plate: Color(0xFF3E3834),
    slab: Color(0xFF2D2825),
    steel: Color(0xFFE3DDD7),
    steel2: Color(0xFFA0978F),
    track: Color(0xFF49413C),
    heat: [Color(0xFF75503A), Color(0xFFB47A57), Color(0xFFF2A274)],
    body: [Color(0xFF49413C), Color(0xFF75503A), Color(0xFFB47A57), Color(0xFFF2A274)],
    bodyBase: Color(0xFF342E2A),
    bodyLine: Color(0xFF1E1A18),
  );

  /// Bronze plate for records, with its dark text (AA on bronze).
  static const bronze = Color(0xFFE9D3A2);
  static const onBronze = Color(0xFF1B1510);

  @override
  TekColors copyWith() => this;

  @override
  TekColors lerp(TekColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension TekColorsContext on BuildContext {
  /// The palette of the surface this widget sits on.
  TekColors get c => Theme.of(this).extension<TekColors>() ?? TekColors.dark;
  TextTheme get t => Theme.of(this).textTheme;
}

/// Font families bundled in assets/fonts (pubspec.yaml).
abstract final class AppFonts {
  static const display = 'BricolageGrotesque'; // hero titles and big numbers only

  /// The phone's own text face (San Francisco, Roboto), as the tour uses. The web has no such
  /// guarantee, so web previews keep the bundled Geist.
  static const String? ui = kIsWeb ? 'Geist' : null;
}

/// Spacing tokens (multiples of 4 dp).
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double base = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

/// Minimum tap target 48×48 dp (Constitution VI, WCAG 2.1 AA).
abstract final class AppSizes {
  static const double minTapTarget = 48;
  static const double buttonHeight = 52; // pill buttons
  static const double borderRadius = 14;
  static const double borderRadiusLg = 20;
  static const double heroRadius = 28;
  static const double cardElevation = 0;
}

/// The display face, for hero titles and big numbers. Everything else uses the text theme.
abstract final class AppText {
  static TextStyle hero(double size, {Color? color}) => TextStyle(
        fontFamily: AppFonts.display,
        fontWeight: FontWeight.w700,
        fontSize: size,
        height: 1.04,
        letterSpacing: -0.015 * size,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// Numbers in rows and tiles.
  static TextStyle number(double size, {Color? color}) => TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: size,
        height: 1.15,
        letterSpacing: -0.02 * size,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

abstract final class AppTheme {
  static final ThemeData dark = _build(Brightness.dark, TekColors.dark);
  static final ThemeData light = _build(Brightness.light, TekColors.light);

  /// Theme of the dark hero cards ([HeroCard]), whatever the mode of the screen.
  static final ThemeData hero = _build(Brightness.dark, TekColors.hero);

  static ThemeData _build(Brightness brightness, TekColors c) {
    final background = c.bg, surface = c.group, raised = c.fill, border = c.sep;
    final text = c.text, textSecondary = c.text2, primary = c.tint, onPrimary = c.on, error = c.bad;
    final pill = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.buttonHeight / 2),
    );
    const buttonText = TextStyle(
      fontFamily: AppFonts.ui,
      fontWeight: FontWeight.w600,
      fontSize: 17,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      extensions: [c],
      fontFamily: AppFonts.ui,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: onPrimary,
        secondary: raised,
        onSecondary: text,
        tertiary: c.good,
        onTertiary: c.on,
        surface: surface,
        onSurface: text,
        onSurfaceVariant: textSecondary,
        surfaceContainerHighest: raised,
        outline: border,
        outlineVariant: border,
        error: error,
        onError: c.bg,
      ),
      scaffoldBackgroundColor: background,
      canvasColor: background,
      cardTheme: CardThemeData(
        elevation: AppSizes.cardElevation,
        color: surface,
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.borderRadiusLg),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.ui,
          fontWeight: FontWeight.w600,
          fontSize: 17,
          color: text,
        ),
      ),
      textTheme: _buildTextTheme(text, textSecondary),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          backgroundColor: raised,
          side: BorderSide.none,
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: text,
          minimumSize: const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
          textStyle: buttonText.copyWith(fontSize: 15),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: text,
        showCheckmark: false,
        labelStyle: TextStyle(fontFamily: AppFonts.ui, fontWeight: FontWeight.w500, fontSize: 15, color: text),
        secondaryLabelStyle:
            TextStyle(fontFamily: AppFonts.ui, fontWeight: FontWeight.w600, fontSize: 15, color: background),
        checkmarkColor: background,
        side: BorderSide.none,
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: raised,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.borderRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.borderRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.borderRadius),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.base,
          vertical: AppSpacing.md,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primary : c.track,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: raised,
        circularTrackColor: raised,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.track,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: raised,
        contentTextStyle: TextStyle(fontFamily: AppFonts.ui, color: text),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.borderRadius)),
      ),
      listTileTheme: ListTileThemeData(iconColor: textSecondary),
      dividerColor: border,
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      iconTheme: IconThemeData(color: textSecondary),
    );
  }

  /// Apple's default sizes for text; Bricolage only for the display styles.
  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    TextStyle ui(double size, FontWeight w, Color c, {double height = 1.3, double tracking = 0}) => TextStyle(
        fontFamily: AppFonts.ui, fontSize: size, fontWeight: w, height: height, letterSpacing: tracking, color: c);
    return TextTheme(
      displayLarge: AppText.hero(54, color: primary),
      displayMedium: AppText.hero(42, color: primary),
      displaySmall: AppText.hero(32, color: primary),
      headlineLarge: ui(34, FontWeight.w700, primary, height: 1.2, tracking: -0.6),
      headlineMedium: ui(28, FontWeight.w700, primary, height: 1.2, tracking: -0.5),
      headlineSmall: ui(22, FontWeight.w700, primary, height: 1.25, tracking: -0.3),
      titleLarge: ui(20, FontWeight.w600, primary, height: 1.25, tracking: -0.2),
      titleMedium: ui(17, FontWeight.w600, primary, tracking: -0.1),
      titleSmall: ui(15, FontWeight.w600, primary),
      bodyLarge: ui(17, FontWeight.w400, primary, tracking: -0.1),
      bodyMedium: ui(15, FontWeight.w400, secondary),
      bodySmall: ui(13, FontWeight.w400, secondary, height: 1.38),
      labelLarge: ui(15, FontWeight.w600, primary),
      labelMedium: ui(13, FontWeight.w600, secondary),
      labelSmall: ui(12, FontWeight.w600, secondary),
    );
  }
}
