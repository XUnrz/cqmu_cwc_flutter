import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../utils/format.dart';
import 'glass_panel.dart';

/// 单条输出记录（接口路径 + 响应体）。
class OutputEntry {
  OutputEntry({required this.header, required this.body, this.isError = false});

  final String header;
  final String body;
  final bool isError;
}

class OutputLogController extends ChangeNotifier {
  final List<OutputEntry> _entries = <OutputEntry>[];
  static const int maxEntries = 50;

  List<OutputEntry> get entries => List<OutputEntry>.unmodifiable(_entries);
  bool get isEmpty => _entries.isEmpty;

  void append(OutputEntry entry) {
    _entries.add(entry);
    while (_entries.length > maxEntries) {
      _entries.removeAt(0);
    }
    notifyListeners();
  }

  void clear() {
    _entries.clear();
    notifyListeners();
  }
}

/// 复制文本并用玻璃 toast 反馈。
Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  GlassToast.show(context, message: '已复制到剪贴板', type: GlassToastType.info);
}

/// 响应输出面板：最近若干条请求，支持清空与复制。
class OutputLog extends StatefulWidget {
  const OutputLog({super.key, required this.controller});

  final OutputLogController controller;

  @override
  State<OutputLog> createState() => _OutputLogState();
}

class _OutputLogState extends State<OutputLog> {
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return GlassPanel(
      padding: EdgeInsets.zero,
      radius: 20,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: <Widget>[
                Text('响应输出', style: theme.textTheme.labelLarge),
                const Spacer(),
                GlassIconButton(
                  size: 32,
                  iconSize: 18,
                  semanticLabel: '清空',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: widget.controller.clear,
                ),
              ],
            ),
          ),
          const GlassDivider(),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (BuildContext context, _) {
                if (widget.controller.isEmpty) {
                  return Center(
                    child: Text(
                      '（暂无输出）',
                      style: TextStyle(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  );
                }
                final List<OutputEntry> entries = widget.controller.entries;
                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: entries.length,
                  itemBuilder: (BuildContext context, int i) =>
                      _OutputCard(entry: entries[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OutputCard extends StatelessWidget {
  const _OutputCard({required this.entry});

  final OutputEntry entry;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color accent = entry.isError ? scheme.error : scheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
                border: Border(left: BorderSide(color: accent, width: 3)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      entry.header,
                      style: TextStyle(
                        fontSize: 12,
                        color: entry.isError
                            ? scheme.error
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  GlassIconButton(
                    size: 30,
                    iconSize: 15,
                    semanticLabel: '复制',
                    icon: const Icon(Icons.copy),
                    onPressed: () => copyText(context, entry.body),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: SelectableText(
                entry.body,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 美化 JSON 的只读卡片。
class JsonBlock extends StatelessWidget {
  const JsonBlock({
    super.key,
    required this.title,
    required this.data,
    this.isError = false,
  });

  final String title;
  final Object? data;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String text = data is String ? '$data' : prettyJson(data);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassPanel(
        padding: EdgeInsets.zero,
        radius: 18,
        clipBehavior: Clip.antiAlias,
        tint: isError ? scheme.error : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: isError ? scheme.error : scheme.onSurfaceVariant,
                ),
              ),
            ),
            const GlassDivider(),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SelectableText(
                text,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
