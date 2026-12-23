import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:sm_crypto/sm_crypto.dart';

/// 新版直接登录使用的占位 openId：后端只要求非空，不会绑定微信。
const String directOpenId = '999888';

const String _derTailMarker = '03420004';

String _hex(List<int> bytes) =>
    bytes.map((int b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List _fromHex(String hex) {
  final String value = hex.length.isOdd ? '0$hex' : hex;
  return Uint8List.fromList(
    List<int>.generate(
      value.length ~/ 2,
      (int i) => int.parse(value.substring(i * 2, i * 2 + 2), radix: 16),
    ),
  );
}

/// 把 `/login/pubkey` 的返回值归一化成 SM2 未压缩公钥点（`04 || X || Y`）。
///
/// 兼容 X.509 DER 十六进制、裸 `X||Y`、已带 `04` 的十六进制以及 Base64。
String normalizeSm2PublicKey(String raw) {
  String value = raw.trim();
  if (value.isEmpty) throw const FormatException('SM2 公钥为空');

  if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(value)) {
    try {
      value = _hex(base64Decode(value));
    } on FormatException {
      throw const FormatException('SM2 公钥格式不正确');
    }
  }
  value = value.toLowerCase();

  final int marker = value.indexOf(_derTailMarker);
  if (marker >= 0) {
    final String tail = value.substring(marker + _derTailMarker.length);
    if (tail.length >= 128) return '04${tail.substring(0, 128)}';
  }
  if (value.length == 128) return '04$value';
  if (value.length == 130 && value.startsWith('04')) return value;

  throw const FormatException('SM2 公钥长度不正确');
}

/// 一次 SM2 + AES-256-GCM 组合加密的结果，字段均为 Base64。
class Sm2PasswordCipher {
  const Sm2PasswordCipher({
    required this.encryptedAesKey,
    required this.iv,
    required this.cipherText,
    required this.tag,
  });

  final String encryptedAesKey;
  final String iv;
  final String cipherText;
  final String tag;

  Map<String, String> toParams() => <String, String>{
    'encryptedAesKey': encryptedAesKey,
    'iv': iv,
    'cipherText': cipherText,
    'tag': tag,
    'aad': '',
  };
}

/// 先用随机 AES-256-GCM 密钥加密密码，再用 SM2（C1C2C3）封装该 AES 密钥。
Sm2PasswordCipher encryptPasswordSm2(String password, String publicKey) {
  final String point = normalizeSm2PublicKey(publicKey);
  final Random secure = Random.secure();
  final Uint8List aesKey = Uint8List.fromList(
    List<int>.generate(32, (_) => secure.nextInt(256)),
  );
  final Uint8List iv = Uint8List.fromList(
    List<int>.generate(12, (_) => secure.nextInt(256)),
  );

  final enc.Encrypter encrypter = enc.Encrypter(
    enc.AES(enc.Key(aesKey), mode: enc.AESMode.gcm),
  );
  final List<int> payload = encrypter
      .encryptBytes(utf8.encode(password), iv: enc.IV(iv))
      .bytes;
  if (payload.length < 16) throw StateError('AES-GCM 输出异常');
  final List<int> cipher = payload.sublist(0, payload.length - 16);
  final List<int> tag = payload.sublist(payload.length - 16);

  final String wrappedHex = SM2.encryptBytes(
    data: aesKey,
    publicKey: point,
    mode: SM2CipherMode.C1C2C3,
  );
  final Uint8List wrapped = _fromHex(wrappedHex);

  return Sm2PasswordCipher(
    encryptedAesKey: base64Encode(wrapped),
    iv: base64Encode(iv),
    cipherText: base64Encode(cipher),
    tag: base64Encode(tag),
  );
}
