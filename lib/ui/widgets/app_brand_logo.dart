import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Logo thương hiệu "Thiên Thư" (Phương án 2 — Khung Vòm Cổng Trời & Trang Sách):
/// - Khung vòm Gothic tối giản thanh cao tượng trưng cho khoảng lặng hướng về Trời ("Thiên")
/// - Ánh sao thập tự thanh mảnh tỏa sáng dịu bên trong vòm
/// - Hai trang sách mở cong mềm ở chân vòm ("Thư")
/// - Tông Xanh đêm Thiên Thanh & Vàng Champagne sang trọng, nổi bật tinh tế trên mọi nền
class AppBrandLogo extends StatelessWidget {
  const AppBrandLogo({
    super.key,
    required this.palette,
    this.size = 50,
    this.showShadow = true,
  });

  final ReadingPalette palette;
  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final isDark = palette.brightness == Brightness.dark;
    final radius = size * 0.28;

    const deepNightTop = Color(0xFF1E3349);
    const deepNightBottom = Color(0xFF0F1A27);
    const champagneGold = Color(0xFFE5BC82);
    const softGold = Color(0xFFF7E2C0);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [deepNightTop, deepNightBottom],
        ),
        border: Border.all(
          color: champagneGold.withValues(alpha: isDark ? 0.50 : 0.40),
          width: (size * 0.020).clamp(0.9, 1.6),
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF0B131D)
                      .withValues(alpha: isDark ? 0.45 : 0.24),
                  blurRadius: size * 0.26,
                  offset: Offset(0, size * 0.08),
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        painter: const _ThienThuArchLogoPainter(
          gold: champagneGold,
          lightGold: softGold,
        ),
      ),
    );
  }
}

class _ThienThuArchLogoPainter extends CustomPainter {
  const _ThienThuArchLogoPainter({
    required this.gold,
    required this.lightGold,
  });

  final Color gold;
  final Color lightGold;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    // 1. Khung vòm Cổng Trời thanh cao (pointed sanctuary arch)
    final archPath = Path()
      ..moveTo(w * 0.28, h * 0.65)
      ..lineTo(w * 0.28, h * 0.44)
      ..cubicTo(w * 0.28, h * 0.27, w * 0.39, h * 0.175, cx, h * 0.145)
      ..cubicTo(w * 0.61, h * 0.175, w * 0.72, h * 0.27, w * 0.72, h * 0.44)
      ..lineTo(w * 0.72, h * 0.65);

    // Ánh sáng vàng champagne trong suốt rất dịu tỏa bên trong vòm
    final innerGlowPath = Path.from(archPath)
      ..quadraticBezierTo(cx, h * 0.70, w * 0.28, h * 0.65)
      ..close();

    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.28),
        radius: 0.62,
        colors: [
          lightGold.withValues(alpha: 0.18),
          gold.withValues(alpha: 0.05),
          gold.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(innerGlowPath, glowPaint);

    final mainStroke = (w * 0.028).clamp(1.2, 2.8);
    final thinStroke = (w * 0.016).clamp(0.75, 1.6);
    final rayStroke = (w * 0.021).clamp(1.0, 2.1);

    // Lớp vòm mảnh bên trong tạo chiều sâu kiến trúc
    final innerArch = Path()
      ..moveTo(w * 0.335, h * 0.62)
      ..lineTo(w * 0.335, h * 0.445)
      ..cubicTo(w * 0.335, h * 0.31, w * 0.415, h * 0.23, cx, h * 0.205)
      ..cubicTo(w * 0.585, h * 0.23, w * 0.665, h * 0.31, w * 0.665, h * 0.445)
      ..lineTo(w * 0.665, h * 0.62);

    canvas.drawPath(
      innerArch,
      Paint()
        ..color = gold.withValues(alpha: 0.28)
        ..strokeWidth = thinStroke
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Đường viền chính khung vòm
    canvas.drawPath(
      archPath,
      Paint()
        ..color = gold
        ..strokeWidth = mainStroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );

    // 2. Tia sáng thập tự mảnh cùng 4 tia nhỏ tinh tế ở tâm vòm
    final rayPaint = Paint()
      ..color = lightGold
      ..strokeWidth = rayStroke
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(cx, h * 0.255), Offset(cx, h * 0.565), rayPaint);
    canvas.drawLine(
      Offset(w * 0.42, h * 0.375),
      Offset(w * 0.58, h * 0.375),
      rayPaint,
    );

    final microRayPaint = Paint()
      ..color = lightGold.withValues(alpha: 0.48)
      ..strokeWidth = (w * 0.012).clamp(0.6, 1.2)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.458, h * 0.333),
      Offset(w * 0.542, h * 0.417),
      microRayPaint,
    );
    canvas.drawLine(
      Offset(w * 0.542, h * 0.333),
      Offset(w * 0.458, h * 0.417),
      microRayPaint,
    );
    canvas.drawCircle(
      Offset(cx, h * 0.375),
      (w * 0.022).clamp(0.9, 2.2),
      Paint()..color = lightGold,
    );

    // 3. Hai trang sách mở cong mềm nâng đỡ chân vòm ("Thư")
    final pageWash = Paint()
      ..color = gold.withValues(alpha: 0.13)
      ..style = PaintingStyle.fill;

    final leftPageFill = Path()
      ..moveTo(cx, h * 0.795)
      ..quadraticBezierTo(w * 0.34, h * 0.705, w * 0.145, h * 0.745)
      ..lineTo(w * 0.145, h * 0.645)
      ..quadraticBezierTo(w * 0.34, h * 0.605, cx, h * 0.695)
      ..close();

    final rightPageFill = Path()
      ..moveTo(cx, h * 0.795)
      ..quadraticBezierTo(w * 0.66, h * 0.705, w * 0.855, h * 0.745)
      ..lineTo(w * 0.855, h * 0.645)
      ..quadraticBezierTo(w * 0.66, h * 0.605, cx, h * 0.695)
      ..close();

    canvas.drawPath(leftPageFill, pageWash);
    canvas.drawPath(rightPageFill, pageWash);

    final bookStroke = Paint()
      ..color = gold
      ..strokeWidth = mainStroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final topPages = Path()
      ..moveTo(w * 0.145, h * 0.645)
      ..quadraticBezierTo(w * 0.34, h * 0.605, cx, h * 0.695)
      ..quadraticBezierTo(w * 0.66, h * 0.605, w * 0.855, h * 0.645);
    canvas.drawPath(topPages, bookStroke);

    final bottomPages = Path()
      ..moveTo(w * 0.145, h * 0.745)
      ..quadraticBezierTo(w * 0.34, h * 0.705, cx, h * 0.795)
      ..quadraticBezierTo(w * 0.66, h * 0.705, w * 0.855, h * 0.745);
    canvas.drawPath(bottomPages, bookStroke);

    canvas.drawLine(Offset(w * 0.145, h * 0.645), Offset(w * 0.145, h * 0.745), bookStroke);
    canvas.drawLine(Offset(w * 0.855, h * 0.645), Offset(w * 0.855, h * 0.745), bookStroke);
    canvas.drawLine(Offset(cx, h * 0.695), Offset(cx, h * 0.795), bookStroke);

    // Đường nâng đỡ mảnh dưới chân sách
    final baseCurve = Path()
      ..moveTo(w * 0.22, h * 0.83)
      ..quadraticBezierTo(cx, h * 0.87, w * 0.78, h * 0.83);
    canvas.drawPath(
      baseCurve,
      Paint()
        ..color = gold.withValues(alpha: 0.42)
        ..strokeWidth = thinStroke
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _ThienThuArchLogoPainter oldDelegate) => false;
}
