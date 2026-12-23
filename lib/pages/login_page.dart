import 'dart:async';

import 'package:flutter/material.dart';

import '../services/app_state.dart';
import '../services/cwc_client.dart';
import '../services/session_store.dart';

enum _LoginMode { direct, openId }

/// 登录页：默认走新版 SM2 直接登录，也可切换到旧版微信 OpenID 登录。
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.app});

  final AppState app;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _userNo = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _openId = TextEditingController();
  final TextEditingController _loginCode = TextEditingController();
  final FocusNode _codeFocus = FocusNode();

  bool _obscure = true;
  _LoginMode _mode = _LoginMode.direct;
  bool _submitting = false;
  bool _sending = false;
  bool _autoSent = false;
  int _cooldown = 0;
  Timer? _cooldownTimer;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _loadHints();
  }

  Future<void> _loadHints() async {
    final (String userNo, String password, String openId) =
        await SessionStore.loadLoginHints();
    if (!mounted) return;
    setState(() {
      if (userNo.isNotEmpty) _userNo.text = userNo;
      if (password.isNotEmpty) _password.text = password;
      if (openId.isNotEmpty) {
        _openId.text = openId;
        _mode = _LoginMode.openId;
      }
    });
    if (_autoSent) return;
    if (userNo.isNotEmpty &&
        password.isNotEmpty &&
        (_mode == _LoginMode.direct || openId.isNotEmpty)) {
      _autoSent = true;
      await _sendCode(auto: true);
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _codeFocus.dispose();
    _userNo.dispose();
    _password.dispose();
    _openId.dispose();
    _loginCode.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _cooldown -= 1;
        if (_cooldown <= 0) t.cancel();
      });
    });
  }

  Future<void> _sendCode({bool auto = false}) async {
    if (_sending || _cooldown > 0) return;
    final String userNo = _userNo.text.trim();
    if (userNo.isEmpty) {
      setState(() => _error = '请先输入学号 / 工号');
      return;
    }
    if (!auto) FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
      _info = null;
    });
    try {
      final String target = await widget.app.client.sendLoginCode(userNo);
      if (!mounted) return;
      setState(
        () => _info = '验证码已发送${target.isEmpty ? '' : '至 $target'}，30 秒内可重新获取',
      );
      _startCooldown();
      if (auto) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _codeFocus.requestFocus();
        });
      }
    } on CwcException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _switchMode(_LoginMode mode) {
    if (_mode == mode) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _mode = mode;
      _error = null;
      _info = null;
    });
  }

  Future<void> _login() async {
    final String userNo = _userNo.text.trim();
    final String password = _password.text;
    final bool useOpenId = _mode == _LoginMode.openId;
    final String openId = useOpenId ? _openId.text.trim() : '';
    final String loginCode = _loginCode.text.trim();
    if (userNo.isEmpty || password.isEmpty) {
      setState(() => _error = '请填写学号 / 工号和密码');
      return;
    }
    if (useOpenId && openId.isEmpty) {
      setState(() => _error = '请填写学号、密码和微信 OpenID');
      return;
    }
    if (!useOpenId && loginCode.isEmpty) {
      setState(() => _error = '请填写学号、密码和短信验证码');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
      _info = null;
    });
    try {
      await widget.app.signIn(
        userNo: userNo,
        password: password,
        openId: openId,
        loginCode: loginCode,
      );
    } on CwcException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = '登录失败：$e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              children: <Widget>[
                Icon(Icons.credit_card, size: 56, color: scheme.primary),
                const SizedBox(height: 12),
                Text(
                  '重医一卡通',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '电子卡 · 校园卡 · 缴费 · 全部接口',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<_LoginMode>(
                    showSelectedIcon: false,
                    segments: const <ButtonSegment<_LoginMode>>[
                      ButtonSegment<_LoginMode>(
                        value: _LoginMode.direct,
                        label: Text('账号登录', key: Key('login-mode-direct')),
                        icon: Icon(Icons.person_outline),
                      ),
                      ButtonSegment<_LoginMode>(
                        value: _LoginMode.openId,
                        label: Text('OpenID 登录', key: Key('login-mode-openid')),
                        icon: Icon(Icons.chat_bubble_outline),
                      ),
                    ],
                    selected: <_LoginMode>{_mode},
                    onSelectionChanged: (Set<_LoginMode> value) =>
                        _switchMode(value.first),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _mode == _LoginMode.direct
                      ? '学号 / 工号 + 密码 + 短信验证码，无需填写 OpenID'
                      : '使用已绑定的微信 OpenID（旧版登录流程）',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('login-userno'),
                  controller: _userNo,
                  decoration: const InputDecoration(
                    labelText: '学号 / 工号',
                    prefixIcon: Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('login-password'),
                  controller: _password,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: '密码',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: _obscure ? '显示密码' : '隐藏密码',
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  textInputAction: TextInputAction.next,
                ),
                if (_mode == _LoginMode.openId) ...<Widget>[
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('login-openid'),
                    controller: _openId,
                    decoration: const InputDecoration(
                      labelText: '微信 OpenID',
                      prefixIcon: Icon(Icons.chat_bubble_outline),
                      helperText: '微信授权或已绑定账号的 openId',
                      border: OutlineInputBorder(),
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        key: const Key('login-logincode'),
                        controller: _loginCode,
                        focusNode: _codeFocus,
                        decoration: const InputDecoration(
                          labelText: '短信验证码',
                          prefixIcon: Icon(Icons.sms_outlined),
                          border: OutlineInputBorder(),
                        ),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submitting ? null : _login(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 56,
                      child: OutlinedButton(
                        key: const Key('login-send-code'),
                        onPressed: _sending || _cooldown > 0 ? null : _sendCode,
                        child: Text(
                          _sending
                              ? '发送中…'
                              : _cooldown > 0
                              ? '${_cooldown}s 后重发'
                              : '获取验证码',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const Key('login-submit'),
                  onPressed: _submitting ? null : _login,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login),
                  label: Text(_submitting ? '登录中…' : '登录'),
                ),
                if (_info != null) ...<Widget>[
                  const SizedBox(height: 16),
                  _Message(text: _info!, isError: false),
                ],
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 16),
                  _Message(text: _error!, isError: true),
                ],
                const SizedBox(height: 28),
                Text(
                  '接口地址：$cwcBaseUrl',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.outline,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Web 端受浏览器跨域限制，建议在 Android / iOS / macOS / Windows / Linux 运行。',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.outline,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.isError});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? scheme.errorContainer : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isError
              ? scheme.onErrorContainer
              : scheme.onSecondaryContainer,
        ),
      ),
    );
  }
}
