import 'dart:convert';

import 'package:cqmu_cwc/services/cwc_client.dart';
import 'package:cqmu_cwc/services/login_crypto.dart';
import 'package:cqmu_cwc/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('密码使用 AES-128-ECB/PKCS7 + Base64', () {
    expect(encryptPassword('test123'), 'Cu2rdd4Gy8U3cOkDPJEXzg==');
  });

  test('每次图形验证码 token 为 32 位', () {
    final String token = randomToken();
    expect(token.length, 32);
    expect(RegExp(r'^[a-z0-9]+$').hasMatch(token), isTrue);
  });

  test('从 X.509 DER 中解析 SM2 公钥点', () {
    const String der =
        '3059301306072a8648ce3d020106082a811ccf5501822d03420004'
        'e9beaa6fc8b7341aff9980cf495110675d004a9f4a23ab9db5e073ed80d1e01ac'
        '074352be8befd1618f6e8a0bdd27c27232c5564e84613d4bf8a6ad2d62541c5';
    final String point = normalizeSm2PublicKey(der);
    expect(point.length, 130);
    expect(point.startsWith('04e9beaa6f'), isTrue);
    expect(normalizeSm2PublicKey(point), point);
  });

  test('SM2 + AES-GCM 密码加密字段长度正确', () {
    const String point =
        '04e9beaa6fc8b7341aff9980cf495110675d004a9f4a23ab9db5e073ed80d1e01ac'
        '074352be8befd1618f6e8a0bdd27c27232c5564e84613d4bf8a6ad2d62541c5';
    final Sm2PasswordCipher cipher = encryptPasswordSm2('test123', point);
    expect(base64Decode(cipher.encryptedAesKey).length, 128);
    expect(base64Decode(cipher.iv).length, 12);
    expect(base64Decode(cipher.tag).length, 16);
    expect(cipher.toParams()['aad'], '');
  });
}
