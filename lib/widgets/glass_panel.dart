import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// 内容卡片用的液态玻璃面板。
///
/// 默认走分组玻璃：由 `GlassScaffold` 提供的图层统一渲染，多张卡片共享一次
/// 背景采样。传入 [tint] 时会为这张卡片单独建一层并着色，用来区分"主卡"
/// （余额、房间、进行中的用水）这类需要视觉层级的区块。
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.tint,
    this.width,
    this.margin,
    this.clipBehavior = Clip.none,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final double? width;
  final EdgeInsetsGeometry? margin;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final Color? tintColor = tint;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return GlassContainer(
      shape: LiquidRoundedSuperellipse(borderRadius: radius),
      padding: padding,
      width: width,
      margin: margin,
      clipBehavior: clipBehavior,
      useOwnLayer: tintColor != null,
      settings: tintColor == null
          ? null
          : LiquidGlassSettings(
              // 主色种子本身明度低，浅色模式着色太重会压住卡片文字。
              glassColor: tintColor.withValues(alpha: dark ? 0.24 : 0.15),
              thickness: 24,
              blur: 10,
              lightIntensity: 0.6,
              saturation: 1.45,
            ),
      child: child,
    );
  }
}

/// 卡片内的小号半透明胶囊（标签、状态、数值）。
///
/// 玻璃卡片上再叠玻璃会明显发灰，这类小标签统一用低透明度的实色叠加。
class GlassTag extends StatelessWidget {
  const GlassTag({
    super.key,
    required this.label,
    this.color,
    this.textColor,
    this.icon,
  });

  final String label;
  final Color? color;
  final Color? textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color accent = color ?? scheme.primary;
    final Color content = textColor ?? accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: content),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: content,
            ),
          ),
        ],
      ),
    );
  }
}
