import 'package:flutter/material.dart';

/// 玻璃折射需要背后有内容，这里提供一层跟随主题色的柔和渐变壁纸。
///
/// 背景是液态玻璃的成像基础：玻璃只会"放大并弯折"它背后的颜色，
/// 底色越平坦，卡片看起来就越像一块白色塑料。
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, this.child});

  final Widget? child;

  /// 背景主色：`GlassScaffold` 的上下边缘渐隐需要与背景一致的颜色，
  /// 否则深色模式下会出现一条黑边。
  static Color baseColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF0B1020)
        : const Color(0xFFE9F1FF);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool dark = scheme.brightness == Brightness.dark;
    final List<Color> base = dark
        ? const <Color>[Color(0xFF0B1020), Color(0xFF221041), Color(0xFF07202B)]
        : const <Color>[Color(0xFFDCE9FF), Color(0xFFF0DDFF), Color(0xFFD9F4EC)];
    final double tint = dark ? 0.7 : 0.62;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: base,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          _Blob(
            color: scheme.primary,
            alignment: const Alignment(-0.9, -1.0),
            alpha: tint,
          ),
          _Blob(
            color: scheme.tertiary,
            alignment: const Alignment(1.0, 0.0),
            alpha: tint * 0.95,
          ),
          _Blob(
            color: scheme.secondary,
            alignment: const Alignment(-0.9, 1.0),
            alpha: tint * 0.85,
          ),
          _Blob(
            color: scheme.primary,
            alignment: const Alignment(0.6, 1.2),
            alpha: tint * 0.45,
          ),
          ?child,
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.color,
    required this.alignment,
    required this.alpha,
  });

  final Color color;
  final Alignment alignment;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: alignment,
          radius: 1.4,
          colors: <Color>[
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.5),
            color.withValues(alpha: 0),
          ],
          stops: const <double>[0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}
