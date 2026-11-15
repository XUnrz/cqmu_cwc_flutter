import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../data/api_catalog.dart';
import '../../data/catalog_index.dart';
import '../../services/app_state.dart';
import '../../services/cwc_client.dart';
import '../../theme/accent_theme.dart';
import '../../utils/format.dart';
import '../../widgets/glass_action_button.dart';
import '../../widgets/output_log.dart';

/// 我的：会话信息、外观、接口地址、退出登录。
class MyTab extends StatelessWidget {
  const MyTab({super.key, required this.app});

  final AppState app;

  static const List<(ThemeMode, String)> _modes = <(ThemeMode, String)>[
    (ThemeMode.system, '跟随系统'),
    (ThemeMode.light, '浅色'),
    (ThemeMode.dark, '深色'),
  ];

  Future<void> _logout(BuildContext context) async {
    final bool? ok = await GlassDialog.show<bool>(
      context: context,
      title: '退出登录',
      message: '将清除本地会话，需要重新输入账号密码。',
      actions: <GlassDialogAction>[
        GlassDialogAction(
          label: '取消',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        GlassDialogAction(
          label: '退出',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (ok == true) await app.signOut();
  }

  static Widget _header(BuildContext context, String text) {
    final ThemeData theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.primary,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String token = app.current.accessToken;
    final int modeIndex = _modes.indexWhere(
      ((ThemeMode mode, String label) m) => m.$1 == app.themeMode,
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: <Widget>[
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.glass,
          header: _header(context, '当前会话'),
          children: <Widget>[
            _InfoRow(label: '姓名', value: app.current.userName),
            _InfoRow(label: '学号 / 工号', value: app.current.userNo),
            _InfoRow(label: 'userId', value: app.current.userId),
            _InfoRow(label: '部门', value: app.current.departmentName),
            _InfoRow(label: 'OpenID', value: app.current.openId),
            _InfoRow(label: 'accessToken', value: maskToken(token)),
            GlassListTile(
              title: const Text('复制 token'),
              leading: const Icon(Icons.copy_all_outlined),
              onTap: () => copyText(context, token),
            ),
          ],
        ),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.glass,
          header: _header(context, '外观'),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: GlassSegmentedControl(
                selectedIndex: modeIndex < 0 ? 0 : modeIndex,
                onSegmentSelected: (int i) => app.setThemeMode(_modes[i].$1),
                segments: <GlassSegment>[
                  for (final (ThemeMode mode, String label) in _modes)
                    GlassSegment(label: label, id: mode.name),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '主题色',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 9,
                    runSpacing: 10,
                    children: <Widget>[
                      for (final AccentTheme accent in AccentTheme.values)
                        _AccentDot(
                          accent: accent,
                          selected: app.accent == accent,
                          onTap: () => app.setAccent(accent),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.glass,
          header: _header(context, '接口信息'),
          children: <Widget>[
            _InfoRow(label: '接口地址', value: cwcBaseUrl),
            _InfoRow(label: '接口总数', value: '${apiCatalog.length} 个'),
            _InfoRow(label: '模块数', value: '${catalogModules.length} 个'),
            GlassListTile(
              title: const Text('复制接口地址'),
              leading: const Icon(Icons.copy),
              onTap: () => copyText(context, cwcBaseUrl),
            ),
          ],
        ),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.glass,
          header: _header(context, '说明'),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const <Widget>[
                  _Note(
                    text:
                        '密码在客户端用 AES-128-ECB 加密后提交；账号、密码与 OpenID 保存在本地，用于自动填充并自动获取验证码。',
                  ),
                  _Note(text: '开阀会暂扣押金，用完请及时在水控页关阀结算。'),
                  _Note(text: '遇到账务异常，请以学校一卡通系统记录为准。'),
                  _Note(text: '所有接口按 API抓取.md 收录，可在「接口」页搜索、填参并调用。'),
                  _Note(text: 'POST 多为写操作，目录页调用前会二次确认。'),
                  _Note(text: 'Web 端可能被浏览器跨域（CORS）拦截，建议使用原生端。'),
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Center(
            child: GlassActionButton(
              icon: Icons.logout,
              label: '退出登录',
              onTap: () => _logout(context),
              width: 180,
              height: 52,
              textColor: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
      ],
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final AccentTheme accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Tooltip(
      message: accent.label,
      child: SizedBox(
        width: 46,
        height: 46,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: accent.seedFor(theme.brightness),
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? scheme.onSurface : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: selected
                  ? Icon(Icons.check, color: scheme.onPrimary, size: 20)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value.isEmpty ? '—' : value,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('· '),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
