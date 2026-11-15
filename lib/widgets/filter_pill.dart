import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// 紧凑的胶囊筛选按钮（模块筛选等）。
///
/// `GlassChip` 内部是固定无限宽度的玻璃按钮，放进横向滚动行会被压到
/// 最小宽度并截断文字，所以这里直接用 [GlassContainer] 包 [InkWell]，
/// 让胶囊按内容自然撑开；选中态单独建层并着主色。
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return GlassContainer(
      shape: const LiquidRoundedSuperellipse(borderRadius: 17),
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      useOwnLayer: selected,
      settings: selected
          ? LiquidGlassSettings(
              glassColor: scheme.primary.withValues(alpha: 0.32),
              thickness: 24,
              blur: 8,
              lightIntensity: 0.6,
              saturation: 1.4,
            )
          : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              label,
              softWrap: false,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
