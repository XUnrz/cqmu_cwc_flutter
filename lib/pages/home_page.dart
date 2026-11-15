import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../services/app_state.dart';
import '../theme/glass_background.dart';
import 'payment_code_page.dart';
import 'tabs/catalog_tab.dart';
import 'tabs/home_tab.dart';
import 'tabs/my_tab.dart';
import 'tabs/water_tab.dart';

/// 主界面：玻璃标签栏 + 悬浮导航层。
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.app, this.initialIndex = 0});

  final AppState app;
  final int initialIndex;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;
  String? _catalogModule;
  bool _expiredDialogShown = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    widget.app.client.onTokenExpired = _handleTokenExpired;
  }

  void _openCatalog([String? module]) {
    setState(() {
      _index = 2;
      _catalogModule = module;
    });
  }

  void _openPaymentCode() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaymentCodePage(app: widget.app),
      ),
    );
  }

  Future<void> _handleTokenExpired() async {
    if (_expiredDialogShown || !mounted) return;
    _expiredDialogShown = true;
    await GlassDialog.show<void>(
      context: context,
      title: '登录状态已失效',
      message: '请重新登录后继续使用。',
      actions: <GlassDialogAction>[
        GlassDialogAction(
          label: '重新登录',
          isPrimary: true,
          onPressed: () {
            Navigator.of(context).pop();
            _expiredDialogShown = false;
            Navigator.of(context).popUntil((Route<dynamic> r) => r.isFirst);
            widget.app.signOut();
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final List<Widget> tabs = <Widget>[
      HomeTab(app: widget.app, onOpenCatalog: _openCatalog),
      WaterTab(app: widget.app, isActive: _index == 1),
      CatalogTab(
        app: widget.app,
        initialModule: _catalogModule,
        onModuleConsumed: () => _catalogModule = null,
      ),
      MyTab(app: widget.app),
    ];
    const List<(IconData, IconData, String)> items = <(IconData, IconData, String)>[
      (Icons.dashboard_outlined, Icons.dashboard, '首页'),
      (Icons.water_drop_outlined, Icons.water_drop, '水控'),
      (Icons.api_outlined, Icons.api, '接口'),
      (Icons.person_outline, Icons.person, '我的'),
    ];

    return GlassScaffold(
      // 玻璃条浮在内容之上时，列表首行会被顶部的边缘遮罩挡住而无法点击，
      // 这里让 body 严格落在两条玻璃条之间。
      extendBody: false,
      background: const GlassBackground(),
      appBar: GlassAppBar(
        title: const Text('重医一卡通'),
        leading: Icon(
          Icons.credit_card,
          color: scheme.primary,
          key: const Key('home-brand'),
        ),
        actions: <Widget>[
          GlassIconButton(
            key: const Key('home-payment-code'),
            semanticLabel: '付款码',
            icon: const Icon(Icons.qr_code_2),
            onPressed: _openPaymentCode,
          ),
        ],
      ),
      bottomBar: GlassTabBar.bottom(
        selectedIndex: _index,
        onTabSelected: (int i) => setState(() => _index = i),
        selectedIconColor: scheme.primary,
        unselectedIconColor: scheme.onSurfaceVariant,
        selectedLabelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        indicatorColor: scheme.primary.withValues(alpha: 0.12),
        extraButton: GlassTabBarExtraButton(
          label: '付款码',
          icon: const Icon(
            Icons.qr_code_2,
            key: Key('home-payment-code-fab'),
          ),
          onTap: _openPaymentCode,
        ),
        tabs: <GlassTab>[
          for (final (IconData icon, IconData active, String label) in items)
            GlassTab(
              label: label,
              icon: Icon(icon),
              activeIcon: Icon(active),
            ),
        ],
      ),
      body: IndexedStack(index: _index, children: tabs),
    );
  }
}
