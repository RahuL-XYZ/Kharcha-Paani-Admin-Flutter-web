import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'theme_storage_stub.dart'
    if (dart.library.js_interop) 'theme_storage_web.dart';

const _preferenceKey = 'kp_admin_theme';
const sidebarLight = Color(0xff0f172a);
const sidebarDark = Color(0xff020617);
const emerald = Color(0xff047857);
const chartGreen = Color(0xff10b981);

final themeProvider = NotifierProvider<PortalTheme, ThemeMode>(PortalTheme.new);

class PortalTheme extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    try {
      return switch (readThemePreference(_preferenceKey)) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      };
    } on Object {
      return ThemeMode.system;
    }
  }

  void set(ThemeMode mode) {
    state = mode;
    try {
      writeThemePreference(_preferenceKey, mode.name);
    } on Object {
      // The selected theme still applies when browser storage is unavailable.
    }
  }
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final surface = dark ? const Color(0xff0f172a) : Colors.white;
  final background = dark ? const Color(0xff020617) : const Color(0xfff8fafc);
  final text = dark ? const Color(0xfff1f5f9) : const Color(0xff0f172a);
  final muted = dark ? const Color(0xff94a3b8) : const Color(0xff475569);
  final border = dark ? const Color(0xff1e293b) : const Color(0xffe2e8f0);
  final primary = dark ? const Color(0xff6ee7b7) : emerald;
  final scheme =
      ColorScheme.fromSeed(seedColor: emerald, brightness: brightness).copyWith(
        primary: primary,
        surface: surface,
        surfaceContainerLowest: background,
        surfaceContainerLow: dark
            ? const Color(0xff111c30)
            : const Color(0xfff8fafc),
        surfaceContainerHigh: dark
            ? const Color(0xff1e293b)
            : const Color(0xfff1f5f9),
        onSurface: text,
        onSurfaceVariant: muted,
        outline: dark ? const Color(0xff475569) : const Color(0xff94a3b8),
        outlineVariant: border,
        primaryContainer: dark
            ? const Color(0xff052e25)
            : const Color(0xffecfdf5),
        onPrimaryContainer: primary,
      );
  final radius = BorderRadius.circular(12);
  final outline = OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: border),
  );
  final theme = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    fontFamily: 'Inter',
    dividerColor: border,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
        borderSide: BorderSide(color: primary, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: emerald,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: surface,
        foregroundColor: text,
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
  );
  final styles = theme.textTheme;
  TextStyle heading(TextStyle? base, double size) => base!.copyWith(
    fontFamily: 'Plus Jakarta Sans',
    fontWeight: FontWeight.w700,
    fontSize: size,
    letterSpacing: -0.3,
  );
  return theme.copyWith(
    textTheme: styles.copyWith(
      headlineSmall: heading(styles.headlineSmall, 24),
      titleLarge: heading(styles.titleLarge, 20),
      titleMedium: heading(styles.titleMedium, 16),
      titleSmall: heading(styles.titleSmall, 14),
      bodyMedium: styles.bodyMedium?.copyWith(fontSize: 13),
      bodySmall: styles.bodySmall?.copyWith(color: muted, fontSize: 12),
      labelLarge: styles.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
    ),
  );
}
