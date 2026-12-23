import 'package:flutter/material.dart';

import '../models/session.dart';
import '../theme/accent_theme.dart';
import 'cwc_client.dart';
import 'session_store.dart';
import 'settings_store.dart';

/// 全局登录态：持有 [CwcClient] 与当前 [session]。
class AppState extends ChangeNotifier {
  AppState({CwcClient? client}) : client = client ?? CwcClient();

  final CwcClient client;
  CwcSession? session;
  ThemeMode themeMode = ThemeMode.system;
  AccentTheme accent = AccentTheme.blue;

  bool restoring = true;
  bool busy = false;

  bool get isLoggedIn => session != null && session!.isLoggedIn;

  CwcSession get current => session ?? CwcSession.empty;

  Future<void> restore() async {
    restoring = true;
    notifyListeners();
    session = await SessionStore.load();
    themeMode = await SettingsStore.loadThemeMode();
    accent = await SettingsStore.loadAccent();
    restoring = false;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (themeMode == mode) return;
    themeMode = mode;
    notifyListeners();
    await SettingsStore.saveThemeMode(mode);
  }

  Future<void> setAccent(AccentTheme value) async {
    if (accent == value) return;
    accent = value;
    notifyListeners();
    await SettingsStore.saveAccent(value);
  }

  Future<void> signIn({
    required String userNo,
    required String password,
    String openId = '',
    String loginCode = '',
    String validateCode = '',
  }) async {
    final String cleanOpenId = openId.trim();
    busy = true;
    notifyListeners();
    try {
      final CwcSession s = cleanOpenId.isEmpty
          ? await client.loginDirect(
              userNo: userNo,
              password: password,
              loginCode: loginCode,
              validateCode: validateCode,
            )
          : await client.login(
              userNo: userNo,
              password: password,
              openId: cleanOpenId,
              loginCode: loginCode,
              validateCode: validateCode,
            );
      session = s;
      await SessionStore.save(s);
      await SessionStore.saveLoginHints(userNo, password, cleanOpenId);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    session = null;
    await SessionStore.clear();
    notifyListeners();
  }
}
