/// Material [ThemeData] built from [KashoTokens] (ui-direction v2 §2, §3):
/// tonal layering and hairlines instead of shadows, no ink ripples, the
/// inverse pill as the primary button, Inter everywhere with the serif for
/// titles. Widgets mostly use Kasho components; this theme makes the few
/// Material pieces left (text selection, snackbars, dialogs, progress)
/// match.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'kasho_page_transition.dart';
import 'kasho_tokens.dart';

/// Builds the app themes.
abstract final class KashoTheme {
  /// Light theme.
  static ThemeData get light => _build(KashoTokens.light, Brightness.light);

  /// Dark theme.
  static ThemeData get dark => _build(KashoTokens.dark, Brightness.dark);

  /// Status and navigation bars for [theme] as shown (also mid
  /// cross-fade): icons that contrast with the theme, whatever the
  /// phone's own mode, and a navigation bar in the background colour
  /// (ui-direction v3 §11).
  static SystemUiOverlayStyle systemBars(ThemeData theme) {
    final light = theme.brightness == Brightness.light;
    final icons = light ? Brightness.dark : Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: const Color(0x00000000),
      statusBarIconBrightness: icons,
      // iOS reads the bar's brightness, the opposite of its icons.
      statusBarBrightness: theme.brightness,
      systemNavigationBarColor:
          (theme.extension<KashoTokens>() ?? KashoTokens.dark).bg,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarDividerColor: const Color(0x00000000),
    );
  }

  static ThemeData _build(KashoTokens t, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: t.accent,
      onPrimary: t.onAccent,
      secondary: t.accent,
      onSecondary: t.onAccent,
      error: t.attention,
      onError: t.bg,
      surface: t.surface,
      onSurface: t.textPrimary,
      onSurfaceVariant: t.textSecondary,
      surfaceContainerHighest: t.raised,
      surfaceContainerHigh: t.raised,
      surfaceContainer: t.surface,
      surfaceContainerLow: t.surface,
      surfaceContainerLowest: t.bg,
      outline: t.hairlineStrong,
      outlineVariant: t.hairline,
      inverseSurface: t.inverse,
      onInverseSurface: t.onInverse,
      surfaceTint: Colors.transparent,
      shadow: Colors.transparent,
    );
    TextStyle c(TextStyle s, Color color) => s.copyWith(color: color);
    final text = TextTheme(
      displayLarge: c(KashoType.hero, t.textPrimary),
      displayMedium: c(KashoType.hero, t.textPrimary),
      displaySmall: c(KashoType.display, t.textPrimary),
      headlineMedium: c(KashoType.display, t.textPrimary),
      headlineSmall: c(KashoType.title, t.textPrimary),
      titleLarge: c(KashoType.title, t.textPrimary),
      titleMedium: c(KashoType.headline, t.textPrimary),
      titleSmall: c(KashoType.label, t.textPrimary),
      bodyLarge: c(KashoType.body, t.textPrimary),
      bodyMedium: c(KashoType.callout, t.textPrimary),
      bodySmall: c(KashoType.caption, t.textSecondary),
      labelLarge: c(KashoType.button, t.textPrimary),
      labelMedium: c(KashoType.label, t.textSecondary),
      labelSmall: c(KashoType.caption, t.textSecondary),
    );
    final control = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(KashoTokens.rControl),
    );
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(KashoTokens.rControl),
          borderSide: BorderSide(color: color, width: width),
        );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Inter',
      textTheme: text,
      scaffoldBackgroundColor: t.bg,
      // One page transition everywhere (kasho_page_transition.dart).
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values)
            p: const KashoPageTransitionsBuilder(),
        },
      ),
      canvasColor: t.bg,
      extensions: [t],
      // No ink: controls dim on press instead (v2 §3.1).
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: t.accent,
        selectionColor: t.accent.withValues(alpha: 0.3),
        selectionHandleColor: t.accent,
      ),
      iconTheme: IconThemeData(
        color: t.textPrimary,
        size: KashoTokens.iconSize,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: t.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: c(KashoType.headline, t.textPrimary),
        foregroundColor: t.textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.raised,
        isDense: true,
        border: border(t.hairline),
        enabledBorder: border(t.hairline),
        focusedBorder: border(t.accent, 1.2),
        errorBorder: border(t.attention),
        focusedErrorBorder: border(t.attention, 1.2),
        labelStyle: c(KashoType.callout, t.textSecondary),
        hintStyle: c(KashoType.body, t.textTertiary),
        helperStyle: c(KashoType.caption, t.textTertiary),
        errorStyle: c(KashoType.caption, t.attention),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: t.scrim,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(KashoTokens.rSheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KashoTokens.rSheet),
        ),
        titleTextStyle: c(KashoType.title, t.textPrimary),
        contentTextStyle: c(KashoType.body, t.textSecondary),
      ),
      dividerTheme: DividerThemeData(color: t.hairline, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.raised,
        elevation: 0,
        contentTextStyle: c(KashoType.callout, t.textPrimary),
        actionTextColor: t.accent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KashoTokens.rControl),
          side: BorderSide(color: t.hairline),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.accent,
        linearTrackColor: t.hairline,
        circularTrackColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.onAccent : t.textTertiary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.accent : t.raised,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.accent : t.hairlineStrong,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.textSecondary,
          minimumSize: const Size(48, 48),
          textStyle: KashoType.label,
          shape: control,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.inverse,
          foregroundColor: t.onInverse,
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          textStyle: KashoType.button,
          elevation: 0,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: t.raised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: control.copyWith(side: BorderSide(color: t.hairline)),
        textStyle: c(KashoType.body, t.textPrimary),
      ),
    );
  }
}
