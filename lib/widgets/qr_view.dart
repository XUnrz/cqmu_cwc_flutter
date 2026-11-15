import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:zxing2/qrcode.dart';

/// 把文本内容绘制成二维码。二维码本身必须保持不透明白底，
/// 因此只在外层套一个玻璃相框。
class QrView extends StatelessWidget {
  const QrView({super.key, required this.data, this.size = 248});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    QRCode? qr;
    try {
      qr = Encoder.encode(data, ErrorCorrectionLevel.m);
    } catch (_) {
      qr = null;
    }
    final QRCode? code = qr;
    final double inner = size * 0.88;
    return GlassContainer.card(
      useOwnLayer: true,
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.06),
      shape: const LiquidRoundedSuperellipse(borderRadius: 20),
      child: Center(
        child: SizedBox(
          width: inner,
          height: inner,
          child: Container(
            color: Colors.white,
            child: code == null || code.matrix == null
                ? const Center(
                    child: Text(
                      '二维码生成失败',
                      style: TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                  )
                : CustomPaint(
                    painter: _QrPainter(code),
                    child: const SizedBox.expand(),
                  ),
          ),
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.qr);

  final QRCode qr;

  @override
  void paint(Canvas canvas, Size size) {
    final matrix = qr.matrix;
    if (matrix == null) return;
    final Paint fg = Paint()..color = Colors.black;
    final double cell = size.shortestSide / matrix.width;
    for (int y = 0; y < matrix.height; y++) {
      for (int x = 0; x < matrix.width; x++) {
        if (matrix.get(x, y) == 1) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5),
            fg,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => oldDelegate.qr != qr;
}
