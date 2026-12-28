import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/radar_controller.dart';
import '../theme/app_colors.dart';

class RadarPainter extends CustomPainter {
  RadarPainter(this.radar) : super(repaint: radar);

  final RadarController radar;

  late Offset _center;
  late double _radius; // 최대 거리에 해당하는 반지름

  @override
  void paint(Canvas canvas, Size size) {
    _center = Offset(size.width / 2, size.height - 65);
    _radius = min(size.width / 2 - 65, size.height - 65 - 45);
    if (_radius <= 0) return;

    _drawBackground(canvas);
    if (radar.scanning && radar.receiving) _drawTrail(canvas);
    _drawRings(canvas);
    _drawWarningLine(canvas);
    _drawSpokes(canvas);
    _drawScanRange(canvas);
    if (radar.connected) _drawScanLine(canvas);
    _drawPoints(canvas);
    _drawSensor(canvas);
  }

  /// 센서 각도(오른쪽 0도, 왼쪽 180도)와 반지름을 화면 좌표로 바꾼다.
  Offset _position(num angle, double r) {
    final rad = angle * pi / 180;
    return Offset(_center.dx + r * cos(rad), _center.dy - r * sin(rad));
  }

  double _toRadius(num distance) => distance / radar.maxDistance * _radius;

  double get _warningRadius => min(_toRadius(radar.warningDistance), _radius);

  /// 중심에서 펼친 부채꼴. drawArc는 시계 방향이라 각도 부호를 바꾼다.
  void _drawWedge(Canvas canvas, num from, num to, double r, Color color) {
    canvas.drawArc(
      Rect.fromCircle(center: _center, radius: r),
      -to * pi / 180,
      (to - from) * pi / 180,
      true,
      Paint()..color = color,
    );
  }

  Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  void _drawBackground(Canvas canvas) {
    _drawWedge(canvas, 0, 180, _radius, AppColors.radarFill);
    _drawWedge(
      canvas,
      0,
      180,
      _warningRadius,
      AppColors.warning.withValues(alpha: 0.13),
    );
  }

  /// 스캔 선이 지나온 자리. 옅은 부채꼴을 겹쳐서 점점 흐려지게 한다.
  void _drawTrail(Canvas canvas) {
    const length = 50;
    final angle = radar.angle;
    for (var i = 1; i <= length; i++) {
      final tail = (angle - radar.direction * i).clamp(
        min(radar.startAngle, angle),
        max(radar.endAngle, angle),
      );
      _drawWedge(
        canvas,
        min(angle, tail),
        max(angle, tail),
        _radius,
        AppColors.accent.withValues(alpha: 0.016 * (1 - i / length)),
      );
    }
  }

  void _drawRings(Canvas canvas) {
    final paint = _line(AppColors.radarRing, 1);
    for (var i = 1; i <= 4; i++) {
      final r = _radius * i / 4;
      canvas.drawArc(
        Rect.fromCircle(center: _center, radius: r),
        pi,
        pi,
        false,
        paint,
      );
      final label = '${(radar.maxDistance * i / 4).round()}';
      for (final side in [-1, 1]) {
        _drawText(
          canvas,
          label,
          _center + Offset(side * r, 20),
          AppColors.subText,
          14,
        );
      }
    }
  }

  void _drawWarningLine(Canvas canvas) {
    final r = _warningRadius;
    final step = 10 / r; // 5만큼 긋고 5만큼 띄운다
    final paint = _line(AppColors.warning, 1);
    for (var a = pi; a < 2 * pi; a += step) {
      canvas.drawArc(
        Rect.fromCircle(center: _center, radius: r),
        a,
        min(step / 2, 2 * pi - a),
        false,
        paint,
      );
    }
  }

  void _drawSpokes(Canvas canvas) {
    final paint = _line(AppColors.radarSpoke, 1);
    for (var angle = 0; angle <= 180; angle += 30) {
      canvas.drawLine(_center, _position(angle, _radius), paint);
      final isSide = angle % 180 == 0;
      _drawText(
        canvas,
        '$angle°',
        _position(angle, _radius + (isSide ? 26 : 18)) +
            Offset(0, isSide ? -10 : -6),
        AppColors.text,
        15,
      );
    }
  }

  void _drawScanRange(Canvas canvas) {
    final paint = _line(AppColors.accent.withValues(alpha: 0.55), 1);
    for (final angle in [radar.startAngle, radar.endAngle]) {
      for (var r = 0.0; r < _radius; r += 10) {
        canvas.drawLine(
          _position(angle, r),
          _position(angle, min(r + 3, _radius)),
          paint,
        );
      }
    }
  }

  void _drawScanLine(Canvas canvas) {
    canvas.drawLine(
      _center,
      _position(radar.angle, _radius),
      _line(AppColors.scanLine, 3),
    );
  }

  void _drawPoints(Canvas canvas) {
    radar.points.forEach((angle, distance) {
      if (distance > radar.maxDistance) return;
      final isNear = distance <= radar.warningDistance;
      canvas.drawCircle(
        _position(angle, _toRadius(distance)),
        isNear ? 4 : 5.5,
        Paint()..color = isNear ? AppColors.warning : AppColors.point,
      );
    });

    // 물체 번호
    for (final (i, o) in radar.objects.indexed) {
      final isNear = o.distance <= radar.warningDistance;
      _drawText(
        canvas,
        '${i + 1}',
        _position(o.angle, _toRadius(o.distance) + 22),
        isNear ? AppColors.warning : AppColors.point,
        16,
        bold: true,
      );
    }
  }

  void _drawSensor(Canvas canvas) {
    canvas.drawCircle(_center, 8, Paint()..color = AppColors.text);
    _drawText(
      canvas,
      '센서 (cm)',
      _center + const Offset(0, 20),
      AppColors.subText,
      14,
    );
  }

  /// [position]이 글자의 가운데가 되게 그린다.
  void _drawText(
    Canvas canvas,
    String text,
    Offset position,
    Color color,
    double size, {
    bool bold = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontFamily: 'Segoe UI',
          fontFamilyFallback: const ['Malgun Gothic'],
          fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      position - Offset(painter.width / 2, painter.height / 2),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(RadarPainter oldDelegate) => oldDelegate.radar != radar;
}
