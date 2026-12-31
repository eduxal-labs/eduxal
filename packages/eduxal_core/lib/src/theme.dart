// Eduxal brand: paper, ink, teal accent, red only for danger. Light theme only.
// Plus Jakarta Sans for headings, Inter for body. A cool light page with white rounded groups (Dec 20 look).

import 'package:material_ui/material_ui.dart';

abstract final class Ex {
  static const paper = Color(0xFFF5F6F8);
  static const paper2 = Color(0xFFEEF0F3);
  static const paper3 = Color(0xFFE8EBEF);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF141A4A);
  static const ink2 = Color(0xFF2A3170);
  static const muted = Color(0xFF5B6080);
  static const faint = Color(0xFFA3A9B8);
  static const line = Color(0xFFE5E7EB);
  static const line2 = Color(0xFFEDEFF2);
  static const line3 = Color(0xFFD3D8DF);
  static const teal = Color(0xFF00BFA5);
  static const tealInk = Color(0xFF00695C);
  static const tealSoft = Color(0xFFE3F7F2);
  static const red = Color(0xFFE0443A);
  static const redInk = Color(0xFFB8302A);
  static const redSoft = Color(0xFFFDE8E6);
  static const amberSoft = Color(0xFFFFF1D6);
  static const amberInk = Color(0xFF7A4D00);
  static const infoSoft = Color(0xFFEEF0F8);

  static const body = 'packages/eduxal_core/Inter';
  static const head = 'packages/eduxal_core/PlusJakartaSans';

  /// Width at and above which the app uses the desktop layout (sidebar, tables, side panels).
  static const wide = 900.0;

  /// A text style in the body font; variable fonts need the weight as a variation too.
  static TextStyle text({double size = 15, FontWeight weight = FontWeight.w400, Color color = ink, double? height}) => TextStyle(
    fontFamily: body,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
    color: color,
    height: height,
  );

  static TextStyle heading({double size = 18, FontWeight weight = FontWeight.w700, Color color = ink}) => TextStyle(
    fontFamily: head,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
    color: color,
    letterSpacing: -0.02 * size,
    height: 1.15,
  );

  static TextStyle get mutedSmall => text(size: 13, color: muted);
  static TextStyle get strong => text(weight: FontWeight.w600);
  static const logo = AssetImage('assets/logo.png', package: 'eduxal_core');
}

/// The corner radii of the whole app, in one place. Buttons, icon buttons, tabs, choice chips and fields share one small
/// smooth radius (no pills); badges are smaller; only photos, avatars, dots and switches are round.
abstract final class Rad {
  static const double button = 10;
  static const double chip = 10;
  static const double icon = 10;
  static const double field = 10;
  static const double badge = 6;
  static const double tip = 8;
  static const double menu = 14;
  static const double card = 18;
  static const double dialog = 18;
  static const double sheet = 24;

  static BorderRadius get b => BorderRadius.circular(button);
  static BorderRadius get f => BorderRadius.circular(field);
  static BorderRadius get g => BorderRadius.circular(badge);
}

/// The one height of a control in a row: buttons, fields, selects, search, icon buttons and tabs. Also the smallest touch target.
const double kControl = 44;

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= Ex.wide;

ThemeData eduxalTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Ex.ink,
    brightness: Brightness.light,
    primary: Ex.ink,
    onPrimary: Colors.white,
    secondary: Ex.teal,
    onSecondary: Ex.ink,
    error: Ex.redInk,
    surface: Ex.paper,
    onSurface: Ex.ink,
    surfaceContainerLowest: Ex.white,
    surfaceContainerLow: Ex.paper2,
    surfaceContainer: Ex.paper2,
    surfaceContainerHigh: Ex.paper3,
    surfaceContainerHighest: Ex.paper3,
    outline: Ex.line3,
    outlineVariant: Ex.line,
  );
  final rect = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.button));
  const btnSize = Size(64, kControl);
  final btnText = Ex.text(size: 14, weight: FontWeight.w600);
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Rad.field),
    borderSide: BorderSide(color: c, width: w),
  );

  return ThemeData(
    useMaterial3: true,
    // No ripples, no ink splashes: a press is a quiet tint.
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Ex.ink.withValues(alpha: 0.05),
    hoverColor: Ex.ink.withValues(alpha: 0.04),
    focusColor: Ex.ink.withValues(alpha: 0.06),
    colorScheme: scheme,
    scaffoldBackgroundColor: Ex.paper,
    fontFamily: Ex.body,
    dividerColor: Ex.line,
    textSelectionTheme: TextSelectionThemeData(cursorColor: Ex.ink, selectionColor: Ex.teal.withValues(alpha: 0.25), selectionHandleColor: Ex.tealInk),
    dividerTheme: const DividerThemeData(color: Ex.line, space: 1, thickness: 1),
    textTheme: TextTheme(
      displaySmall: Ex.heading(size: 30, weight: FontWeight.w800),
      headlineMedium: Ex.heading(size: 26, weight: FontWeight.w800),
      headlineSmall: Ex.heading(size: 22, weight: FontWeight.w800),
      titleLarge: Ex.heading(size: 18),
      titleMedium: Ex.heading(size: 15),
      titleSmall: Ex.text(size: 14, weight: FontWeight.w600),
      bodyLarge: Ex.text(size: 15),
      bodyMedium: Ex.text(size: 14),
      bodySmall: Ex.text(size: 13, color: Ex.muted),
      labelLarge: btnText,
      labelMedium: Ex.text(size: 12.5, weight: FontWeight.w600),
      labelSmall: Ex.text(size: 11.5, weight: FontWeight.w600, color: Ex.muted),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Ex.paper,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Ex.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: Ex.heading(size: 18),
      shape: const Border(bottom: BorderSide(color: Ex.line)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Ex.ink,
        foregroundColor: Colors.white,
        shape: rect,
        minimumSize: btnSize,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: btnText,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        disabledBackgroundColor: Ex.paper3,
        disabledForegroundColor: Ex.faint,
      ).copyWith(side: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? const BorderSide(color: Ex.line) : null)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Ex.ink,
        backgroundColor: Ex.white,
        side: const BorderSide(color: Ex.line3),
        shape: rect,
        minimumSize: btnSize,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: btnText,
        padding: const EdgeInsets.symmetric(horizontal: 18),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Ex.tealInk, textStyle: btnText, shape: rect, minimumSize: btnSize, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: Ex.ink,
        hoverColor: Ex.paper3,
        minimumSize: const Size(kControl, kControl),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.icon)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Ex.white,
      // As the web: inputs keep their white fill on hover.
      hoverColor: Colors.transparent,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      constraints: const BoxConstraints(minHeight: kControl),
      floatingLabelBehavior: FloatingLabelBehavior.never,
      border: border(Ex.line3),
      enabledBorder: border(Ex.line3),
      focusedBorder: border(Ex.teal, 2),
      errorBorder: border(Ex.redInk),
      focusedErrorBorder: border(Ex.redInk, 2),
      labelStyle: Ex.text(size: 14, color: Ex.muted),
      floatingLabelStyle: Ex.text(size: 14, weight: FontWeight.w600, color: Ex.ink),
      hintStyle: Ex.text(size: 14, color: Ex.faint),
      helperStyle: Ex.text(size: 12.5, color: Ex.muted),
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Ex.white,
      selectedColor: Ex.ink,
      side: const BorderSide(color: Ex.line3),
      labelStyle: Ex.text(size: 13, weight: FontWeight.w600),
      secondaryLabelStyle: Ex.text(size: 13, weight: FontWeight.w600, color: Colors.white),
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.chip)),
      showCheckmark: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Ex.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.dialog)),
      titleTextStyle: Ex.heading(size: 18),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Ex.paper,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: Ex.line3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Rad.sheet))),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Ex.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Ex.tealSoft,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => Ex.text(
          size: 12,
          weight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? Ex.ink : Ex.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? Ex.tealInk : Ex.muted, size: 22)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: Ex.ink,
      contentTextStyle: Ex.text(size: 14, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.card)),
      width: null,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: Ex.ink, borderRadius: BorderRadius.circular(Rad.tip)),
      textStyle: Ex.text(size: 12.5, color: Colors.white, weight: FontWeight.w500),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      // Above the control, so it is never cut off at the bottom of the window.
      preferBelow: false,
      verticalOffset: 24,
      waitDuration: const Duration(milliseconds: 250),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(Ex.white),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        shadowColor: const WidgetStatePropertyAll(Colors.transparent),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(10)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Rad.menu),
            side: const BorderSide(color: Ex.line3),
          ),
        ),
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(
      style: MenuItemButton.styleFrom(
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.button)),
        textStyle: Ex.text(size: 14.5, weight: FontWeight.w500),
        foregroundColor: Ex.ink,
        iconColor: Ex.muted,
      ).copyWith(overlayColor: const WidgetStatePropertyAll(Ex.paper3)),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(Ex.white),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Rad.field),
            side: const BorderSide(color: Ex.line),
          ),
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: Ex.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Rad.card),
        side: const BorderSide(color: Ex.line),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: Ex.ink,
      unselectedLabelColor: Ex.muted,
      labelStyle: Ex.text(size: 14, weight: FontWeight.w700),
      unselectedLabelStyle: Ex.text(size: 14, weight: FontWeight.w500),
      indicatorColor: Ex.teal,
      dividerColor: Ex.line,
      tabAlignment: TabAlignment.start,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: Ex.muted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.field)),
      titleTextStyle: Ex.text(size: 15, weight: FontWeight.w600),
      subtitleTextStyle: Ex.text(size: 13, color: Ex.muted),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Ex.teal, linearTrackColor: Ex.paper3),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Ex.ink : null),
      side: const BorderSide(color: Ex.line3, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : Ex.faint),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Ex.teal : Ex.paper3),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Ex.teal : Ex.line3),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Ex.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Rad.menu),
        side: const BorderSide(color: Ex.line),
      ),
      elevation: 0,
      textStyle: Ex.text(size: 14),
    ),
    visualDensity: VisualDensity.standard,
  );
}
