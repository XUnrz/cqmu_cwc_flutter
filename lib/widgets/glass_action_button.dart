import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// 带可见文字的 glass 按钮。
///
/// `GlassButton.label` 只写入语义树、不会绘制，因此文字必须走
/// `GlassButton.custom` 的 `child`；这里统一封装图标、配色与禁用态。
class GlassActionButton extends StatelessWidget {
  const GlassActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.enabled = true,
    this.style = GlassButtonStyle.filled,
    this.width,
    this.height = 44,
    this.borderRadius = 12,
    this.fontSize = 14,
    this.textColor,
    this.busy = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool enabled;
  final GlassButtonStyle style;
  final double? width;
  final double height;
  final double borderRadius;
  final double fontSize;
  final Color? textColor;

  /// 显示进度环替代图标，用于提交中、请求中等状态。
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    // 库里的 prominent 只是更厚更不透明的玻璃，并不会填充主色，
    // 所以文字统一用可读的实色，靠字重区分主次。
    final Color foreground =
        textColor ??
        switch (style) {
          GlassButtonStyle.transparent => scheme.onSurface,
          _ => scheme.primary,
        };
    final Color content = enabled
        ? foreground
        : foreground.withValues(alpha: 0.45);
    return GlassButton.custom(
      onTap: onTap,
      enabled: enabled,
      style: style,
      label: label,
      width: width,
      height: height,
      shape: LiquidRoundedSuperellipse(borderRadius: borderRadius),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (busy)
            GlassProgressIndicator.circular(
              size: fontSize + 4,
              strokeWidth: 2,
              color: content,
            )
          else if (icon != null)
            Icon(icon, size: fontSize + 4, color: content),
          if (busy || icon != null) const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: content,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 二级页返回键：`GlassAppBar` 只在 pinned/导航壳场景自动生成返回按钮，
/// 普通路由需要显式把它放进 `leading`。
class GlassBackButton extends StatelessWidget {
  const GlassBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.of(context)?.canPop != true) {
      return const SizedBox.shrink();
    }
    final TargetPlatform platform = Theme.of(context).platform;
    final bool chevron =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
    return GlassIconButton(
      size: 40,
      iconSize: 20,
      semanticLabel: '返回',
      icon: Icon(chevron ? Icons.arrow_back_ios_new : Icons.arrow_back),
      onPressed: () => Navigator.of(context).pop(),
    );
  }
}
