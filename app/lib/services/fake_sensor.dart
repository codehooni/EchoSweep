import 'dart:async';
import 'dart:math';

/// 보드 없이 화면을 확인하기 위한 가상 센서.
/// 펌웨어처럼 60ms마다 각도와 거리를 하나씩 보낸다.
class FakeSensor {
  FakeSensor({required this.onMeasured});

  final void Function(int angle, int distance) onMeasured;

  static const _interval = Duration(milliseconds: 60);

  // 가상 물체: 가운데 각도, 폭의 절반, 거리(cm)
  static const _objects = [
    (angle: 150, halfWidth: 7, distance: 34),
    (angle: 45, halfWidth: 7, distance: 86),
    (angle: 108, halfWidth: 4, distance: 142),
  ];

  final _random = Random();
  Timer? _timer;
  double _angle = 90;
  int _direction = 1;
  int _startAngle = 0;
  int _endAngle = 180;
  int speed = 30;

  void start({
    required int angle,
    required int startAngle,
    required int endAngle,
    required int speed,
  }) {
    stop();
    this.speed = speed;
    _startAngle = startAngle;
    _endAngle = endAngle;
    _angle = angle.toDouble();
    _timer = Timer.periodic(_interval, (_) => _measure());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void setRange(int start, int end) {
    _startAngle = start;
    _endAngle = end;
  }

  void _measure() {
    _angle += _direction * speed * _interval.inMilliseconds / 1000;
    if (_angle >= _endAngle) {
      _angle = _endAngle.toDouble();
      _direction = -1;
    } else if (_angle <= _startAngle) {
      _angle = _startAngle.toDouble();
      _direction = 1;
    }

    var distance = 0;
    for (final o in _objects) {
      if ((_angle - o.angle).abs() <= o.halfWidth) {
        distance = o.distance + _random.nextInt(3) - 1; // 실제 센서처럼 1cm씩 흔들림
      }
    }
    onMeasured(_angle.round(), distance);
  }
}
