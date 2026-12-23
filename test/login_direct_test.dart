import 'dart:convert';

import 'package:cqmu_cwc/services/cwc_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const String _pubkey =
    '3059301306072a8648ce3d020106082a811ccf5501822d03420004'
    'e9beaa6fc8b7341aff9980cf495110675d004a9f4a23ab9db5e073ed80d1e01ac'
    '074352be8befd1618f6e8a0bdd27c27232c5564e84613d4bf8a6ad2d62541c5';

http.Response _json(Map<String, Object> body) => http.Response(
  jsonEncode(body),
  200,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('直接登录走 /login/pubkey + /login/doLoginSm2，openId 固定为 999888', () async {
    Map<String, String>? form;
    final CwcClient client = CwcClient(
      client: MockClient((http.Request request) async {
        if (request.url.path == '/wechatApi/login/pubkey') {
          return _json(<String, Object>{
            'status': 'SUCCESS',
            'message': '操作成功',
            'data': _pubkey,
          });
        }
        if (request.url.path == '/wechatApi/login/doLoginSm2') {
          form = request.bodyFields;
          return _json(<String, Object>{
            'status': 'SUCCESS',
            'message': '操作成功',
            'data': <String, Object>{
              'accessToken': 't',
              'userId': 'U1',
              'userNo': '2026001',
            },
          });
        }
        return _json(<String, Object>{
          'status': 'FAIL',
          'message': '未实现',
          'data': '',
        });
      }),
    );

    final session = await client.loginDirect(
      userNo: '2026001',
      password: 'secret',
      loginCode: '123456',
    );

    expect(form, isNotNull);
    expect(form!['userno'], '2026001');
    expect(form!['openId'], '999888');
    expect(form!['loginCode'], '123456');
    expect(form!['aad'], '');
    expect(form!.containsKey('password'), isFalse);
    expect(base64Decode(form!['encryptedAesKey']!).length, 128);
    expect(base64Decode(form!['iv']!).length, 12);
    expect(base64Decode(form!['tag']!).length, 16);
    expect(session.isLoggedIn, isTrue);
    expect(session.openId, '');
    expect(client.baseUrl, 'https://cycwc.cqmu.edu.cn/wechatApi');
  });

  test('旧版 openId 登录仍走 /login/doLogin 且保存 openId', () async {
    Map<String, String>? form;
    final CwcClient client = CwcClient(
      client: MockClient((http.Request request) async {
        if (request.url.path == '/wechatApi/login/doLogin') {
          form = request.bodyFields;
          return _json(<String, Object>{
            'status': 'SUCCESS',
            'message': '操作成功',
            'data': <String, Object>{
              'accessToken': 't',
              'userId': 'U1',
              'userNo': '2026001',
            },
          });
        }
        return _json(<String, Object>{
          'status': 'FAIL',
          'message': '未实现',
          'data': '',
        });
      }),
    );

    final session = await client.login(
      userNo: '2026001',
      password: 'secret',
      openId: 'OPENID',
    );

    expect(form!['openId'], 'OPENID');
    expect(form!.containsKey('encryptedAesKey'), isFalse);
    expect(session.openId, 'OPENID');
  });
}
