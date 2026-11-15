import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'services/app_state.dart';
import 'theme/glass_background.dart';

/// 应用根组件：恢复本地会话后决定进入登录页还是主界面。
class CwcApp extends StatefulWidget {
  const CwcApp({super.key, this.app});

  final AppState? app;

  @override
  State<CwcApp> createState() => _CwcAppState();
}

class _CwcAppState extends State<CwcApp> {
  late final AppState _app = widget.app ?? AppState();

  @override
  void initState() {
    super.initState();
    _app.restore();
  }

  @override
  void dispose() {
    if (widget.app == null) _app.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _app,
      builder: (BuildContext context, _) {
        return MaterialApp(
          title: '重医一卡通',
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: _app.themeMode,
          locale: const Locale('zh', 'CN'),
          supportedLocales: const <Locale>[Locale('zh', 'CN'), Locale('en')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: _app.restoring
              ? const _SplashPage()
              : _app.isLoggedIn
                  ? HomePage(app: _app)
                  : LoginPage(app: _app),
          // 页面用 GlassScaffold 而非 Material，路由内没有 Material 提供的
          // DefaultTextStyle；不补这一层，未指定颜色的 Text 会落到 WidgetsApp
          // 的红字报错样式（红字 + 黄色下划线）。
          builder: (BuildContext context, Widget? child) => DefaultTextStyle(
            style: Theme.of(context).textTheme.bodyMedium!,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }

  ThemeData _theme(Brightness brightness) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: _app.accent.seed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      // 页面统一由 GlassScaffold 提供背景，Material 层保持透明避免叠色。
      scaffoldBackgroundColor: Colors.transparent,
      dialogTheme: const DialogThemeData(backgroundColor: Colors.transparent),
      inputDecorationTheme: const InputDecorationTheme(isDense: true),
      listTileTheme: const ListTileThemeData(dense: true),
    );
  }
}

class _SplashPage extends StatelessWidget {
  const _SplashPage();

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      background: const GlassBackground(),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.credit_card, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            const GlassProgressIndicator.circular(),
          ],
        ),
      ),
    );
  }
}
