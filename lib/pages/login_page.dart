import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../services/app_state.dart';
import '../services/cwc_client.dart';
import '../services/session_store.dart';
import '../theme/glass_background.dart';
import '../widgets/glass_action_button.dart';
import '../widgets/glass_panel.dart';

/// 账号密码登录：学号 + AES 加密密码 + 微信 OpenID（可选短信验证码）。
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
      if (openId.isNotEmpty) _openId.text = openId;
    });
    if (_autoSent) return;
    if (userNo.isNotEmpty && password.isNotEmpty && openId.isNotEmpty) {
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

  Future<void> _login() async {
    final String userNo = _userNo.text.trim();
    final String password = _password.text;
    final String openId = _openId.text.trim();
    if (userNo.isEmpty || password.isEmpty || openId.isEmpty) {
      setState(() => _error = '请填写学号、密码和微信 OpenID');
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
        loginCode: _loginCode.text.trim(),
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
    final String codeLabel = _sending
        ? '发送中…'
        : _cooldown > 0
        ? '${_cooldown}s 后重发'
        : '获取验证码';
    return GlassScaffold(
      background: const GlassBackground(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
              children: <Widget>[
                Center(
                  child: GlassContainer(
                    width: 84,
                    height: 84,
                    shape: const LiquidOval(),
                    useOwnLayer: true,
                    settings: LiquidGlassSettings(
                      thickness: 30,
                      blur: 10,
                      lightIntensity: 0.7,
                      glassColor: scheme.primary.withValues(alpha: 0.25),
                    ),
                    child: Icon(
                      Icons.credit_card,
                      size: 40,
                      color: scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
                const SizedBox(height: 24),
                // 输入框与按钮直接落在页面环境图层上，保持各自的真实玻璃效果；
                // 外面再套 GlassContainer 会让内部玻璃退化成不发光的实色块。
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    GlassTextField(
                      key: const Key('login-userno'),
                      controller: _userNo,
                      placeholder: '学号 / 工号',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    GlassPasswordField(
                      key: const Key('login-password'),
                      controller: _password,
                      placeholder: '密码',
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    GlassTextField(
                      key: const Key('login-openid'),
                      controller: _openId,
                      placeholder: '微信 OpenID',
                      prefixIcon: const Icon(Icons.chat_bubble_outline),
                      textInputAction: TextInputAction.next,
                      bottom: Padding(
                        padding: const EdgeInsets.only(left: 12, top: 4),
                        child: Text(
                          '微信授权或已绑定账号的 openId，未绑定用户需填写',
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: GlassTextField(
                            key: const Key('login-logincode'),
                            controller: _loginCode,
                            focusNode: _codeFocus,
                            placeholder: '短信验证码',
                            prefixIcon: const Icon(Icons.sms_outlined),
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) {
                              if (!_submitting) _login();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        GlassActionButton(
                          key: const Key('login-send-code'),
                          icon: Icons.send_outlined,
                          label: codeLabel,
                          onTap: () => _sendCode(),
                          enabled: !(_sending || _cooldown > 0),
                          style: GlassButtonStyle.filled,
                          height: 48,
                          fontSize: 13,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    GlassActionButton(
                      key: const Key('login-submit'),
                      icon: Icons.login,
                      busy: _submitting,
                      label: _submitting ? '登录中…' : '登录',
                      onTap: _login,
                      enabled: !_submitting,
                      style: GlassButtonStyle.prominent,
                      width: double.infinity,
                      height: 52,
                      borderRadius: 14,
                    ),
                  ],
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
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Web 端受浏览器跨域限制，建议在 Android / iOS / macOS / Windows / Linux 运行。',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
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
    final Color accent = isError ? scheme.error : scheme.primary;
    return GlassPanel(
      padding: const EdgeInsets.all(12),
      radius: 16,
      tint: accent,
      child: Row(
        children: <Widget>[
          Icon(
            isError ? Icons.error_outline : Icons.info_outline,
            size: 18,
            color: accent,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
