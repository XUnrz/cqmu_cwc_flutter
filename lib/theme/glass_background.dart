import 'package:flutter/material.dart';

/// 玻璃折射需要背后有内容，这里提供一层跟随主题色的柔和渐变壁纸。
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool dark = scheme.brightness == Brightness.dark;
    final double alpha = dark ? 0.40 : 0.26;
    final List<(Color, Alignment)> blobs = <(Color, Alignment)>[
      (scheme.primary.withValues(alpha: alpha), Alignment.topLeft),
      (scheme.tertiary.withValues(alpha: alpha * 0.85), Alignment.bottomRight),
      (scheme.secondary.withValues(alpha: alpha * 0.7), Alignment.centerRight),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const <Color>[Color(0xFF10131A), Color(0xFF171A22)]
              : const <Color>[Color(0xFFF4F6FB), Color(0xFFE9EEF7)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          for (final (Color color, Alignment alignment) in blobs)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: alignment,
                  radius: 0.9,
                  colors: <Color>[color, color.withValues(alpha: 0)],
                ),
              ),
            ),
          ?child,
        ],
      ),
    );
  }
}
