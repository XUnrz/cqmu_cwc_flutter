import 'package:flutter/material.dart';

/// 可选主题色。
///
/// 浅色取低明度、低饱和的"墨色"，深色取高明度的"雾色"：同一种色彩在
/// 白底上用深色显得沉稳，在深底上用浅色才对比足够且不刺眼。
enum AccentTheme {
  blue('墨蓝', Color(0xFF2C4A6E), Color(0xFFA8C3E2)),
  teal('松石', Color(0xFF1D5B55), Color(0xFF94C9C1)),
  green('松林', Color(0xFF3E5A3C), Color(0xFFAFC7A7)),
  orange('琥珀', Color(0xFF8A5A2B), Color(0xFFD9B384)),
  purple('桑紫', Color(0xFF584168), Color(0xFFC6B2DA)),
  rose('酒红', Color(0xFF7C3B4B), Color(0xFFDDA8B2));

  const AccentTheme(this.label, this.lightSeed, this.darkSeed);

  final String label;
  final Color lightSeed;
  final Color darkSeed;

  Color seedFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkSeed : lightSeed;

  static AccentTheme fromName(String? name) {
    for (final AccentTheme accent in values) {
      if (accent.name == name) return accent;
    }
    return blue;
  }
}
