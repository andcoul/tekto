import 'package:flutter/material.dart';

/// The colours of the approved design (2026-12-30, "Tekto gym app screens"), named after gym steel.
/// The greys are further apart than in the design: the owner found them too close to read on a phone.
/// `test/unit/contrast_test.dart` keeps them apart.
abstract final class Palette {
  /// Screen background; text on Chalk and Bumper.
  static const carbon = Color(0xFF07090B);

  /// Cards, filters that are off, the tab bar.
  static const rack = Color(0xFF171B20);

  /// Second buttons, inputs, lines.
  static const steel = Color(0xFF333C45);

  /// Past data and empty plates: never text.
  static const iron = Color(0xFF75828D);

  /// Secondary text.
  static const haze = Color(0xFFC3CBD1);

  /// Headlines, numbers and whatever is selected.
  static const chalk = Color(0xFFF4F4F0);

  /// The one thing to do on a screen.
  static const bumper = Color(0xFFFFD21F);

  /// Under controls that sit on a photo.
  static const overPhoto = Color(0xCC07090B);

  /// Text typed into a Steel field before there is any.
  static const placeholder = Color(0xFFD5DBE0);

  /// The greys on light surfaces: inputs and quiet buttons; lines; past data and empty tracks.
  static const mist = Color(0xFFD3D8DC), wire = Color(0xFFB3BBC1), zinc = Color(0xFF808B94);
}

/// The dark every photo and clip melts into, in both modes.
const heroDark = Palette.carbon;

/// Tekto design tokens (2026-12-30). Read them with `context.c`, so every colour follows light and
/// dark mode. Yellow ([action]) is for the main action and today only; selection is Chalk ([tint]).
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
    required this.action,
    required this.onAction,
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

  /// Selection and progress; text on it.
  final Color tint, on;

  /// The main action and today, the one yellow thing on a screen; text on it.
  final Color action, onAction;

  /// Improvement; error and destructive actions.
  final Color good, bad;

  /// Selected card; positive card; floating bars.
  final Color soft, goodSoft, bar;

  /// Achievements and weak spots.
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
    bg: Palette.carbon,
    group: Palette.rack,
    fill: Palette.steel,
    sep: Palette.steel,
    text: Palette.chalk,
    text2: Palette.haze,
    tint: Palette.chalk,
    on: Palette.carbon,
    action: Palette.bumper,
    onAction: Palette.carbon,
    good: Palette.chalk,
    bad: Color(0xFFFF9A8F),
    soft: Palette.steel,
    goodSoft: Palette.steel,
    bar: Palette.rack,
    warm: Palette.chalk,
    plate: Palette.steel,
    slab: Palette.steel,
    steel: Palette.chalk,
    steel2: Palette.haze,
    track: Palette.iron,
    heat: [Palette.iron, Palette.haze, Palette.chalk],
    body: [Palette.steel, Palette.iron, Palette.haze, Palette.chalk],
    bodyBase: Color(0xFF2E3740),
    bodyLine: Palette.carbon,
  );

  /// The same steel turned round: chalk pages with carbon text. The design shows only the dark look.
  static const light = TekColors(
    bg: Color(0xFFECEEEF),
    group: Color(0xFFFFFFFF),
    fill: Palette.mist,
    sep: Palette.wire,
    text: Palette.carbon,
    text2: Color(0xFF38414A),
    tint: Palette.carbon,
    on: Palette.chalk,
    action: Palette.bumper,
    onAction: Palette.carbon,
    good: Palette.carbon,
    bad: Color(0xFFA82424),
    soft: Palette.mist,
    goodSoft: Palette.mist,
    bar: Color(0xFFFFFFFF),
    warm: Palette.carbon,
    plate: Palette.mist,
    slab: Palette.mist,
    steel: Palette.carbon,
    steel2: Color(0xFF5B6670),
    track: Palette.zinc,
    heat: [Palette.zinc, Color(0xFF4A545D), Palette.carbon],
    body: [Palette.wire, Palette.zinc, Color(0xFF4A545D), Palette.carbon],
    bodyBase: Palette.mist,
    bodyLine: Color(0xFFECEEEF),
  );

  /// Cards and pages that lie on a photo: the same in light and dark mode.
  static const hero = TekColors(
    bg: Palette.rack,
    group: Palette.rack,
    fill: Palette.steel,
    sep: Palette.steel,
    text: Palette.chalk,
    text2: Palette.haze,
    tint: Palette.chalk,
    on: Palette.carbon,
    action: Palette.bumper,
    onAction: Palette.carbon,
    good: Palette.chalk,
    bad: Color(0xFFFF9A8F),
    soft: Palette.steel,
    goodSoft: Palette.steel,
    bar: Palette.rack,
    warm: Palette.chalk,
    plate: Palette.steel,
    slab: Palette.steel,
    steel: Palette.chalk,
    steel2: Palette.haze,
    track: Palette.iron,
    heat: [Palette.iron, Palette.haze, Palette.chalk],
    body: [Palette.steel, Palette.iron, Palette.haze, Palette.chalk],
    bodyBase: Color(0xFF2E3740),
    bodyLine: Palette.rack,
  );

  /// On a Chalk surface: a selected card, the weight block of a workout, the coach's live cue.
  static const chalk = TekColors(
    bg: Palette.chalk,
    group: Palette.chalk,
    fill: Palette.mist,
    sep: Palette.wire,
    text: Palette.carbon,
    text2: Palette.steel,
    tint: Palette.carbon,
    on: Palette.chalk,
    action: Palette.bumper,
    onAction: Palette.carbon,
    good: Palette.carbon,
    bad: Color(0xFFA82424),
    soft: Palette.mist,
    goodSoft: Palette.mist,
    bar: Palette.chalk,
    warm: Palette.carbon,
    plate: Palette.mist,
    slab: Palette.mist,
    steel: Palette.carbon,
    steel2: Palette.steel,
    track: Palette.zinc,
    heat: [Palette.zinc, Color(0xFF4A545D), Palette.carbon],
    body: [Palette.wire, Palette.zinc, Color(0xFF4A545D), Palette.carbon],
    bodyBase: Palette.mist,
    bodyLine: Palette.chalk,
  );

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

/// Font families bundled in assets/fonts (pubspec.yaml): one family, Archivo, in several widths.
abstract final class AppFonts {
  /// Upright and italic, for everything that is read.
  static const ui = 'Archivo';

  /// Archivo Italic whose small letters draw capitals (design/caps-font.mjs), for titles and
  /// buttons. The text itself keeps its normal spelling, so it is read aloud as words.
  static const caps = 'ArchivoCaps';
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
  static const double buttonHeight = 58;

  /// Slant of the main button, of buttons up to 52 high, of filters, and of small square buttons.
  static const double slant = 14, slantMd = 12, slantChip = 11, slantSm = 10;
  static const double cardElevation = 0;
}

/// The type of the design. Titles, numbers and buttons lean; everything that is read stands upright
/// and uses the text theme.
abstract final class AppText {
  static TextStyle _lean(String family, double size, FontWeight weight, double width, double height, Color? color) =>
      TextStyle(
        fontFamily: family,
        fontStyle: FontStyle.italic,
        fontWeight: weight,
        fontVariations: [FontVariation('wdth', width)],
        fontSize: size,
        height: height,
        letterSpacing: 0,
        leadingDistribution: TextLeadingDistribution.even,
        color: color,
      );

  /// Page titles, exercise and workout names: tall, narrow capitals.
  static TextStyle title(double size, {Color? color, double width = 62, double height = 0.9}) =>
      _lean(AppFonts.caps, size, FontWeight.w900, width, height, color);

  /// Big numbers.
  static TextStyle figure(double size, {Color? color, double height = 0.94}) =>
      _lean(AppFonts.ui, size, FontWeight.w900, 62, height, color);

  /// The unit beside a big number.
  static TextStyle unit(double size, {Color? color}) => _lean(AppFonts.ui, size, FontWeight.w900, 75, 1, color);

  /// Buttons and section headings.
  static TextStyle button(double size, {Color? color}) => _lean(AppFonts.caps, size, FontWeight.w900, 75, 1.05, color);

  /// Filters and tabs.
  static TextStyle chip(double size, {Color? color}) => _lean(AppFonts.ui, size, FontWeight.w800, 80, 1.1, color);

  /// Numbers in rows and tiles.
  static TextStyle number(double size, {Color? color}) => TextStyle(
        fontFamily: AppFonts.ui,
        fontWeight: FontWeight.w800,
        fontSize: size,
        height: 1.15,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

/// The slanted shape of buttons, filters and fields: the top edge starts [cut] to the right and the
/// bottom edge ends [cut] to the left. [left] and [right] switch one side straight.
class SlantBorder extends OutlinedBorder {
  const SlantBorder({this.cut = AppSizes.slant, this.left = true, this.right = true, super.side});
  final double cut;
  final bool left, right;

  Path _path(Rect r) => Path()
    ..moveTo(r.left + (left ? cut : 0), r.top)
    ..lineTo(r.right, r.top)
    ..lineTo(r.right - (right ? cut : 0), r.bottom)
    ..lineTo(r.left, r.bottom)
    ..close();

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _path(rect.deflate(side.strokeInset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  SlantBorder copyWith({BorderSide? side}) => SlantBorder(cut: cut, left: left, right: right, side: side ?? this.side);

  @override
  SlantBorder scale(double t) => SlantBorder(cut: cut * t, left: left, right: right, side: side.scale(t));

  @override
  bool operator ==(Object other) =>
      other is SlantBorder && other.cut == cut && other.left == left && other.right == right && other.side == side;

  @override
  int get hashCode => Object.hash(cut, left, right, side);
}

/// The slanted shape of text fields.
class SlantInputBorder extends InputBorder {
  const SlantInputBorder({this.cut = AppSizes.slantMd, super.borderSide = BorderSide.none});
  final double cut;

  SlantBorder get _shape => SlantBorder(cut: cut, side: borderSide);

  @override
  bool get isOutline => true;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _shape.getInnerPath(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _shape.getOuterPath(rect);

  @override
  void paint(Canvas canvas, Rect rect,
          {double? gapStart, double gapExtent = 0.0, double gapPercentage = 0.0, TextDirection? textDirection}) =>
      _shape.paint(canvas, rect);

  @override
  SlantInputBorder copyWith({BorderSide? borderSide}) =>
      SlantInputBorder(cut: cut, borderSide: borderSide ?? this.borderSide);

  @override
  SlantInputBorder scale(double t) => SlantInputBorder(cut: cut * t, borderSide: borderSide.scale(t));

  @override
  bool operator ==(Object other) => other is SlantInputBorder && other.cut == cut && other.borderSide == borderSide;

  @override
  int get hashCode => Object.hash(cut, borderSide);
}

abstract final class AppTheme {
  static final ThemeData dark = _build(Brightness.dark, TekColors.dark);
  static final ThemeData light = _build(Brightness.light, TekColors.light);

  /// Theme of surfaces on a photo, whatever the mode of the screen.
  static final ThemeData hero = _build(Brightness.dark, TekColors.hero);

  /// Theme of Chalk surfaces ([TekColors.chalk]), in both modes.
  static final ThemeData chalk = _build(Brightness.light, TekColors.chalk);

  static ThemeData _build(Brightness brightness, TekColors c) {
    final background = c.bg, surface = c.group, raised = c.fill, border = c.sep;
    final text = c.text, textSecondary = c.text2, error = c.bad;
    const shape = SlantBorder(), square = RoundedRectangleBorder();
    // The main button keeps its look when it can't be pressed, only quieter.
    ButtonStyle main() => FilledButton.styleFrom(
          backgroundColor: c.action,
          foregroundColor: c.onAction,
          disabledBackgroundColor: raised,
          disabledForegroundColor: textSecondary,
          elevation: 0,
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          shape: shape,
          textStyle: AppText.button(23),
        );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      extensions: [c],
      fontFamily: AppFonts.ui,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.tint,
        onPrimary: c.on,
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
        elevation: 0,
        color: surface,
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        shape: square,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: AppText.button(20, color: text),
      ),
      textTheme: _buildTextTheme(text, textSecondary),
      elevatedButtonTheme: ElevatedButtonThemeData(style: main()),
      filledButtonTheme: FilledButtonThemeData(style: main()),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          backgroundColor: raised,
          side: BorderSide.none,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: const SlantBorder(cut: AppSizes.slantMd),
          textStyle: AppText.button(19),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: text,
          minimumSize: const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
          shape: square,
          textStyle: const TextStyle(fontFamily: AppFonts.ui, fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: text)),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: c.tint,
        showCheckmark: false,
        labelStyle: AppText.chip(16, color: text),
        secondaryLabelStyle: AppText.chip(16, color: c.on),
        checkmarkColor: c.on,
        side: BorderSide.none,
        shape: const SlantBorder(cut: AppSizes.slantSm),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: raised,
        hintStyle: TextStyle(
            fontFamily: AppFonts.ui,
            fontSize: 16,
            fontWeight: FontWeight.w400,
            color: brightness == Brightness.dark ? Palette.placeholder : textSecondary),
        border: const SlantInputBorder(),
        enabledBorder: const SlantInputBorder(),
        focusedBorder: SlantInputBorder(borderSide: BorderSide(color: c.tint, width: 2)),
        errorBorder: SlantInputBorder(borderSide: BorderSide(color: error, width: 2)),
        focusedErrorBorder: SlantInputBorder(borderSide: BorderSide(color: error, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.on : c.text),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.tint : c.track),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.tint,
        linearTrackColor: raised,
        circularTrackColor: raised,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.track,
        dragHandleSize: const Size(36, 4),
        shape: square,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: square,
        titleTextStyle: AppText.title(30, color: text, width: 70, height: 0.95),
        contentTextStyle: TextStyle(fontFamily: AppFonts.ui, fontSize: 16, height: 1.4, color: text),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Palette.chalk,
        actionTextColor: Palette.carbon,
        contentTextStyle:
            TextStyle(fontFamily: AppFonts.ui, fontSize: 15, fontWeight: FontWeight.w600, color: Palette.carbon),
        behavior: SnackBarBehavior.floating,
        shape: square,
      ),
      listTileTheme: ListTileThemeData(iconColor: textSecondary),
      dividerColor: border,
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      iconTheme: IconThemeData(color: text),
    );
  }

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    TextStyle ui(double size, FontWeight w, Color c, {double height = 1.35}) =>
        TextStyle(fontFamily: AppFonts.ui, fontSize: size, fontWeight: w, height: height, letterSpacing: 0, color: c);
    return TextTheme(
      displayLarge: AppText.title(72, color: primary, height: 0.86),
      displayMedium: AppText.title(52, color: primary, height: 0.9),
      displaySmall: AppText.title(40, color: primary, height: 0.92),
      headlineLarge: AppText.title(40, color: primary, height: 0.92),
      headlineMedium: AppText.title(34, color: primary, height: 0.95),
      headlineSmall: AppText.button(26, color: primary),
      titleLarge: ui(18, FontWeight.w800, primary, height: 1.2),
      titleMedium: ui(16, FontWeight.w700, primary, height: 1.3),
      titleSmall: ui(15, FontWeight.w700, primary, height: 1.3),
      bodyLarge: ui(16, FontWeight.w400, primary),
      bodyMedium: ui(15, FontWeight.w400, secondary),
      bodySmall: ui(14, FontWeight.w400, secondary),
      labelLarge: ui(15, FontWeight.w600, primary, height: 1.3),
      labelMedium: ui(13, FontWeight.w600, secondary, height: 1.3),
      labelSmall: ui(12, FontWeight.w600, secondary, height: 1.3),
    );
  }
}
