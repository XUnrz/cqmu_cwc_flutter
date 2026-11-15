import 'package:flutter/material.dart';

import 'accent_theme.dart';

/// 构建整个应用的配色。
///
/// Material 3 的 `fromSeed` 会把种子色扩散到所有表面，浅色模式容易得到一层
/// 粉紫的"糖果色"，深色模式则是发灰的紫底。这里只从种子色取主色，表面统一
/// 换成中性色阶：浅色是暖白瓷面 + 墨色文字，深色是石墨底 + 雾面文字，
/// 玻璃卡片负责提供色彩层次，整体更克制。
ThemeData buildAppTheme(AccentTheme accent, Brightness brightness) {
  final bool dark = brightness == Brightness.dark;

  final Color surface = dark
      ? const Color(0xFF121316)
      : const Color(0xFFF6F4EF);
  final Color onSurface = dark
      ? const Color(0xFFE9E7E1)
      : const Color(0xFF1B1C1E);
  final Color onSurfaceVariant = dark
      ? const Color(0xFFA6A8AE)
      : const Color(0xFF5A5F66);
  final Color outline = dark
      ? const Color(0xFF7D8087)
      : const Color(0xFF8B8E94);
  final Color outlineVariant = dark
      ? const Color(0xFF3A3C42)
      : const Color(0xFFD8D5CC);

  final Color primary = accent.seedFor(brightness);
  final Color secondary = _mix(primary, onSurfaceVariant, dark ? 0.45 : 0.55);
  final Color tertiary = dark
      ? const Color(0xFFCDB79A)
      : const Color(0xFF6F5B44);
  final Color ink = dark ? const Color(0xFF14161A) : Colors.white;

  final ColorScheme scheme =
      ColorScheme.fromSeed(
        seedColor: primary,
        brightness: brightness,
      ).copyWith(
        primary: primary,
        onPrimary: ink,
        primaryContainer: _mix(surface, primary, dark ? 0.3 : 0.13),
        onPrimaryContainer: _mix(
          primary,
          dark ? Colors.white : Colors.black,
          dark ? 0.45 : 0.25,
        ),
        inversePrimary: dark ? accent.lightSeed : accent.darkSeed,
        secondary: secondary,
        onSecondary: ink,
        secondaryContainer: _mix(surface, secondary, dark ? 0.26 : 0.12),
        onSecondaryContainer: _mix(
          secondary,
          dark ? Colors.white : Colors.black,
          dark ? 0.5 : 0.3,
        ),
        tertiary: tertiary,
        onTertiary: ink,
        tertiaryContainer: _mix(surface, tertiary, dark ? 0.26 : 0.12),
        onTertiaryContainer: _mix(
          tertiary,
          dark ? Colors.white : Colors.black,
          dark ? 0.5 : 0.3,
        ),
        surface: surface,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        surfaceDim: dark ? const Color(0xFF0C0D0F) : const Color(0xFFE4E1D9),
        surfaceBright: dark ? const Color(0xFF2B2C31) : const Color(0xFFFBFAF6),
        surfaceContainerLowest: dark
            ? const Color(0xFF0B0C0E)
            : const Color(0xFFFFFFFF),
        surfaceContainerLow: dark
            ? const Color(0xFF17181C)
            : const Color(0xFFF1EFE9),
        surfaceContainer: dark
            ? const Color(0xFF1C1D21)
            : const Color(0xFFECE9E2),
        surfaceContainerHigh: dark
            ? const Color(0xFF232428)
            : const Color(0xFFE6E3DB),
        surfaceContainerHighest: dark
            ? const Color(0xFF2B2C31)
            : const Color(0xFFE0DDD4),
        outline: outline,
        outlineVariant: outlineVariant,
        inverseSurface: dark ? const Color(0xFFE9E7E1) : const Color(0xFF26272B),
        onInverseSurface: dark ? const Color(0xFF1B1C1E) : const Color(0xFFF6F4EF),
      );

  final ThemeData base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    // 页面统一由 GlassScaffold 提供背景，Material 层保持透明避免叠色。
    scaffoldBackgroundColor: Colors.transparent,
    dialogTheme: const DialogThemeData(backgroundColor: Colors.transparent),
    inputDecorationTheme: const InputDecorationTheme(isDense: true),
    listTileTheme: const ListTileThemeData(dense: true),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.8)),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.7),
      thickness: 1,
      space: 1,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        side: WidgetStatePropertyAll<BorderSide>(
          BorderSide(color: scheme.outlineVariant),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );

  final TextTheme text = base.textTheme
      .apply(bodyColor: onSurface, displayColor: onSurface)
      .copyWith(
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
        labelLarge: base.textTheme.labelLarge?.copyWith(letterSpacing: 0.2),
      );
  return base.copyWith(textTheme: text);
}

/// 非空版 `Color.lerp`，用于推导容器色与强调色的中间调。
Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t) ?? a;
