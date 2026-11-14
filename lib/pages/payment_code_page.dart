import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../services/app_state.dart';
import '../services/cwc_client.dart';
import '../theme/glass_background.dart';
import '../utils/format.dart';
import '../widgets/glass_action_button.dart';
import '../widgets/qr_view.dart';

/// 付款码（被扫）：本人出示二维码，由收费设备扫描完成扣款。
class PaymentCodePage extends StatefulWidget {
  const PaymentCodePage({super.key, required this.app});

  final AppState app;

  @override
  State<PaymentCodePage> createState() => _PaymentCodePageState();
}

class _PaymentCodePageState extends State<PaymentCodePage> {
  static const int _period = 60;

  final TextEditingController _password = TextEditingController();

  int _countdown = _period;
  String? _code;
  String? _error;
  bool _loading = false;
  bool _polling = false;
  bool _finished = false;
  bool _dialogShowing = false;

  /// 每次重新取码自增，用于丢弃过期的轮询结果。
  int _generation = 0;
  Timer? _timer;

  String get _empId {
    final String emplId = widget.app.current.emplId;
    return emplId.isNotEmpty ? emplId : widget.app.current.userId;
  }
  String get _token => widget.app.current.accessToken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _password.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    if (_empId.isEmpty) {
      setState(() => _error = '登录信息缺少 userId，请重新登录');
      return;
    }
    setState(() => _loading = true);
    try {
      final bool allowed = await _passLimitCheck();
      if (!mounted) return;
      if (!allowed) {
        Navigator.of(context).maybePop();
        return;
      }
      await _loadCode();
    } on CwcException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<bool> _passLimitCheck() async {
    final Map<String, dynamic> r = await widget.app.client.post(
      '/eaccount/pay/check',
      params: <String, String>{'empId': _empId},
      token: _token,
    );
    if (!isSuccess(r)) throw CwcException(messageOf(r).isEmpty ? '消费校验失败' : messageOf(r));
    final Object? data = dataOf(r);
    final Object? over = data is Map ? data['over'] : null;
    final String overText = '$over';
    if (over != true && over != 1 && overText != 'true' && overText != '1') {
      return true;
    }

    final String? password = await _askPassword();
    if (password == null) return false;
    final Map<String, dynamic> check = await widget.app.client.post(
      '/employee/check',
      params: <String, String>{'empId': _empId, 'pwd': password},
      token: _token,
    );
    if (!isSuccess(check)) {
      throw CwcException(messageOf(check).isEmpty ? '密码校验失败' : messageOf(check));
    }
    return true;
  }

  Future<String?> _askPassword() async {
    _password.clear();
    return GlassDialog.show<String>(
      context: context,
      title: '消费超限',
      message: '请输入登录密码后继续。',
      content: GlassPasswordField(
        key: const Key('payment-password'),
        controller: _password,
        placeholder: '登录密码',
        autofocus: true,
        surfaceStyle: GlassSurfaceStyle.solid,
        onSubmitted: (String value) {
          if (value.trim().isNotEmpty) Navigator.of(context).pop(value.trim());
        },
      ),
      actions: <GlassDialogAction>[
        GlassDialogAction(
          label: '取消',
          onPressed: () => Navigator.of(context).pop(),
        ),
        GlassDialogAction(
          label: '确定',
          isPrimary: true,
          onPressed: () {
            final String value = _password.text.trim();
            if (value.isEmpty) return;
            Navigator.of(context).pop(value);
          },
        ),
      ],
    );
  }

  Future<void> _loadCode() async {
    if (!mounted) return;
    _generation++;
    final int generation = _generation;
    _timer?.cancel();
    setState(() {
      _loading = true;
      _error = null;
      _finished = false;
    });
    try {
      final Map<String, dynamic> r = await widget.app.client.post(
        '/eaccount/transKey',
        params: <String, String>{'empId': _empId},
        token: _token,
      );
      if (!mounted || generation != _generation) return;
      if (!isSuccess(r)) {
        throw CwcException(messageOf(r).isEmpty ? '获取付款码失败' : messageOf(r));
      }
      final String code = '${dataOf(r) ?? ''}';
      if (code.isEmpty || code == 'null') throw CwcException('未获取到付款码');
      setState(() {
        _code = code;
        _countdown = _period;
        _loading = false;
      });
      _startPolling();
    } on CwcException catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _code = null;
        _error = e.message;
      });
    }
  }

  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  Future<void> _tick() async {
    if (_polling || _finished || !mounted || _code == null) return;
    if (_countdown <= 1) {
      await _loadCode();
      return;
    }
    setState(() => _countdown--);

    _polling = true;
    final int generation = _generation;
    final String code = _code!;
    try {
      final Map<String, dynamic> r = await widget.app.client.post(
        '/eaccount/transKey/result',
        params: <String, String>{'empId': _empId, 'qrCode': code},
        token: _token,
      );
      if (!mounted || generation != _generation) return;
      if (!isSuccess(r)) return;
      final Object? data = dataOf(r);
      final String state = data is Map ? '${data['isPay'] ?? ''}'.trim() : '';
      if (state == '已使用') {
        _finished = true;
        _timer?.cancel();
        await _showPaid(
          data is Map ? data.cast<String, dynamic>() : <String, dynamic>{},
        );
        if (!mounted || generation != _generation) return;
        await _loadCode();
      } else if (state == '二维码已过期') {
        await _loadCode();
      }
    } on CwcException {
      // 网络波动不打断轮询，下一秒继续查询。
    } finally {
      _polling = false;
    }
  }

  Future<void> _showPaid(Map<String, dynamic> data) async {
    if (!mounted || _dialogShowing) return;
    _dialogShowing = true;
    final String wallet = '${data['walletId'] ?? ''}';
    final String walletLabel = switch (wallet) {
      '0' => '电子卡余额',
      '4' => '教工餐余额',
      _ => '账户余额',
    };
    try {
      await GlassDialog.show<void>(
        context: context,
        title: '支付成功',
        maxWidth: 340,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _PaidRow(label: '支付金额', value: '¥${moneyText(data['amount'])}'),
            _PaidRow(label: '商户', value: '${data['marketName'] ?? '—'}'),
            _PaidRow(label: '支付时间', value: '${data['payDate'] ?? '—'}'),
            _PaidRow(
              label: walletLabel,
              value: '¥${moneyText(data['accountValue'])}',
            ),
          ],
        ),
        actions: <GlassDialogAction>[
          GlassDialogAction(
            label: '完成',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      _dialogShowing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String? code = _code;
    return GlassScaffold(
      extendBody: false,
      background: const GlassBackground(),
      appBar: GlassAppBar(
        leading: const GlassBackButton(),
        title: const Text('付款码'),
        actions: <Widget>[
          GlassIconButton(
            key: const Key('payment-refresh'),
            semanticLabel: '刷新二维码',
            onPressed: _code == null || _loading ? null : _loadCode,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: <Widget>[
            GlassContainer.card(
              surfaceStyle: GlassSurfaceStyle.solid,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              color: scheme.surfaceContainerHigh,
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.app.current.userName.isEmpty
                              ? '校园一卡通'
                              : widget.app.current.userName,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      if (_loading && code != null)
                        const GlassProgressIndicator.circular(
                          size: 16,
                          strokeWidth: 2,
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (code == null && _loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 72),
                      child: GlassProgressIndicator.circular(size: 32),
                    )
                  else if (code == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: <Widget>[
                          Icon(Icons.qr_code_2, size: 48, color: scheme.outline),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              _error ?? '暂时无法获取付款码',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          const SizedBox(height: 16),
                          GlassActionButton(
                            icon: Icons.refresh,
                            label: '重试',
                            onTap: _bootstrap,
                            width: 140,
                            height: 48,
                          ),
                        ],
                      ),
                    )
                  else
                    GestureDetector(
                      key: const Key('payment-qr-tap'),
                      onTap: _loading ? null : _loadCode,
                      child: QrView(key: const Key('payment-qr'), data: code),
                    ),
                  if (code != null) ...<Widget>[
                    const SizedBox(height: 16),
                    Text(
                      '$_countdown 秒后自动刷新',
                      key: const Key('payment-countdown'),
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '请将二维码对准扫码设备',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '二维码约 60 秒自动刷新，请将二维码对准扫码设备。',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.outline),
            ),
            const SizedBox(height: 6),
            Text(
              '仅限本人使用，请勿截图或转发。',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.outline),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaidRow extends StatelessWidget {
  const _PaidRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(value, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
