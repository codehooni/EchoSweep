import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../services/fake_sensor.dart';
import '../services/serial_sensor.dart';

typedef DetectedObject = ({int angle, int distance});
typedef LogEntry = ({DateTime time, String message});

/// 화면에 필요한 값과 기능을 모두 가진 클래스.
/// 센서 값이 들어오면 [addMeasurement]를 부르면 된다.
class RadarController extends ChangeNotifier {
  RadarController() {
    _fakeSensor = FakeSensor(onMeasured: addMeasurement);
    _serialSensor = SerialSensor(
      onMeasured: _onSerialMeasured,
      onScanChanged: _setScanning,
      onDisconnected: _onSerialLost,
    );
    _refreshPorts();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  /// 보드 없이 화면을 확인할 때 고르는 항목
  static const fakePort = '가상 센서';

  late final SerialSensor _serialSensor;
  late final FakeSensor _fakeSensor;
  late final Timer _timer;

  // ---- 연결 ----
  List<String> ports = [fakePort];
  final List<int> baudRates = [9600, 57600, 115200];
  String selectedPort = fakePort;
  int baudRate = 115200;
  bool connected = false;
  String? error; // 연결 문제. 없으면 null

  bool get isFake => selectedPort == fakePort;

  /// 보드에서 값이 들어오는 중인지
  bool receiving = false;
  DateTime _lastReceived = DateTime(0);
  Timer? _settingsTimer; // 슬라이더를 움직이는 동안 명령이 몰리지 않게 한다
  Timer? _replyTimer; // 명령을 보낸 뒤 보드의 대답을 기다리는 시간

  // ---- 측정 ----
  bool scanning = false;
  int angle = 90;
  int distance = 0; // cm. 0이면 감지 안 됨
  int direction = 1; // 1: 각도가 커지는 중, -1: 작아지는 중
  final Map<int, int> points = {}; // 각도 => 거리
  List<DetectedObject> objects = []; // 가까운 순서
  final List<LogEntry> logs = []; // 최신이 앞

  // ---- 설정 ----
  int startAngle = 15;
  int endAngle = 165;
  int speed = 30; // 초당 각도
  int maxDistance = 200;
  int warningDistance = 40;

  /// 경고 거리 안에서 가장 가까운 물체. 없으면 null
  DetectedObject? get nearest =>
      objects.isNotEmpty && objects.first.distance <= warningDistance
      ? objects.first
      : null;

  void _onTick() {
    if (!connected) {
      _refreshPorts();
    } else if (receiving &&
        DateTime.now().difference(_lastReceived).inMilliseconds > 1000) {
      receiving = false;
      distance = 0;
      notifyListeners();
    }
  }

  /// COM 포트 목록을 다시 읽는다. 보드를 새로 꽂으면 자동으로 선택한다.
  void _refreshPorts() {
    final names = SerialSensor.listPorts();
    final updated = [...names, fakePort];
    if (listEquals(updated, ports)) return;

    final added = names.where((n) => !ports.contains(n)).toList();
    ports = updated;
    final stLink = SerialSensor.findStLink(added);
    if (stLink != null) {
      selectedPort = stLink;
    } else if (!ports.contains(selectedPort)) {
      selectedPort = fakePort;
    }
    notifyListeners();
  }

  void selectPort(String port) {
    selectedPort = port;
    error = null;
    notifyListeners();
  }

  void selectBaudRate(int value) {
    baudRate = value;
    notifyListeners();
  }

  void toggleConnection() {
    connected ? _disconnect('$selectedPort 연결 해제') : _connect();
    notifyListeners();
  }

  void _connect() {
    error = null;
    if (!isFake && !_serialSensor.open(selectedPort, baudRate)) {
      error = '$selectedPort를 열 수 없습니다. 시리얼 모니터가 켜져 있는지 확인하세요';
      _log('$selectedPort 연결 실패');
      return;
    }
    connected = true;
    _log('$selectedPort 연결됨');
    if (!isFake) {
      // 펌웨어의 서보 범위에 맞춘다
      startAngle = 45;
      endAngle = 135;
      _sendSettings();
    }
  }

  void _disconnect(String message) {
    _settingsTimer?.cancel();
    _replyTimer?.cancel();
    _setScanning(false);
    _serialSensor.close();
    connected = false;
    receiving = false;
    distance = 0;
    points.clear();
    objects = [];
    _log(message);
  }

  void _onSerialLost() {
    _disconnect('$selectedPort 연결 끊김');
    error = '보드와 연결이 끊겼습니다. USB를 확인하세요';
    notifyListeners();
  }

  /// 스캔 시작/정지. 보드에 연결됐으면 보드의 버튼을 누른 것과 같다.
  void toggleScan() {
    if (!connected) return;
    if (isFake) {
      _setScanning(!scanning);
      return;
    }
    // 보드가 START나 STOP으로 대답하면 그때 화면이 바뀐다
    error = null;
    _serialSensor.toggleScan();
    _waitForReply();
    notifyListeners();
  }

  void _waitForReply() {
    _replyTimer?.cancel();
    _replyTimer = Timer(const Duration(seconds: 1), () {
      error = '보드가 응답하지 않습니다. 새 펌웨어를 구웠는지 확인하세요';
      notifyListeners();
    });
  }

  /// 마지막으로 바꾼 뒤 0.15초가 지나면 설정을 보드로 보낸다.
  void _sendSettings() {
    if (!connected || isFake) return;
    _settingsTimer?.cancel();
    _settingsTimer = Timer(const Duration(milliseconds: 150), () {
      _serialSensor
        ..setScanRange(startAngle, endAngle)
        ..setSpeed(speed)
        ..setWarningDistance(warningDistance);
    });
  }

  void _onSerialMeasured(int angle, int distance) {
    // 이미 스캔 중인 보드에 연결한 경우
    if (!scanning) _setScanning(true, isReply: false);
    addMeasurement(angle, distance);
  }

  void _setScanning(bool value, {bool isReply = true}) {
    if (isReply && _replyTimer != null) {
      _replyTimer!.cancel();
      _replyTimer = null;
      error = null;
    }
    if (scanning == value) return;
    scanning = value;
    if (scanning) {
      if (isFake) {
        _fakeSensor.start(
          angle: angle,
          startAngle: startAngle,
          endAngle: endAngle,
          speed: speed,
        );
      }
      _log('스캔 시작');
    } else {
      _fakeSensor.stop();
      _log('스캔 정지');
    }
    notifyListeners();
  }

  /// 스캔을 멈추고 정면(90도)을 본다.
  void moveToCenter() {
    if (!connected) return;
    if (isFake) {
      _setScanning(false);
    } else {
      error = null;
      _serialSensor.moveToCenter();
      _waitForReply(); // 보드가 STOP으로 대답한다
    }
    angle = 90;
    distance = 0;
    _log('정면(90°)으로 이동');
    notifyListeners();
  }

  void setScanRange(int start, int end) {
    if (connected && !isFake) {
      // 서보가 끝에 걸리지 않게 펌웨어가 허용하는 범위
      start = max(start, 15);
      end = min(end, 165);
    }
    if (end - start < 10) return; // 최소 10도는 움직이게
    startAngle = start;
    endAngle = end;
    points.removeWhere((a, _) => a < start || a > end);
    _fakeSensor.setRange(start, end);
    _sendSettings();
    objects = _findObjects();
    notifyListeners();
  }

  void setSpeed(int value) {
    speed = value;
    _fakeSensor.speed = value;
    _sendSettings();
    notifyListeners();
  }

  void setMaxDistance(int value) {
    maxDistance = value;
    objects = _findObjects();
    notifyListeners();
  }

  void setWarningDistance(int value) {
    warningDistance = value;
    _sendSettings();
    notifyListeners();
  }

  /// 센서 값 하나를 받는다. 펌웨어가 보내는 `각도,거리`와 같은 값이다.
  void addMeasurement(int newAngle, int newDistance) {
    if (connected) {
      receiving = true;
      _lastReceived = DateTime.now();
    }
    if (!scanning) return;

    // 지난 각도부터 지금 각도까지 지나온 자리의 예전 점을 지운다.
    final from = (newAngle - angle).abs() > 20 ? newAngle : angle;
    final low = min(from, newAngle);
    final high = max(from, newAngle);
    points.removeWhere(
      (a, _) => a == newAngle || (a >= low && a <= high && a != from),
    );
    if (newDistance > 0) points[newAngle] = newDistance;

    if (newAngle != angle) direction = newAngle > angle ? 1 : -1;
    angle = newAngle;
    distance = newDistance;

    final before = objects;
    objects = _findObjects();
    _logNewObjects(before);
    notifyListeners();
  }

  /// 각도와 거리가 비슷한 점끼리 묶어서 물체로 본다.
  List<DetectedObject> _findObjects() {
    final angles = points.keys.where((a) => points[a]! <= maxDistance).toList()
      ..sort();

    final groups = <List<int>>[];
    for (final a in angles) {
      final isSame =
          groups.isNotEmpty &&
          a - groups.last.last <= 8 &&
          (points[a]! - points[groups.last.last]!).abs() <= 15;
      isSame ? groups.last.add(a) : groups.add([a]);
    }

    return [
      for (final g in groups)
        if (g.length >= 2) // 점 하나는 잡음으로 본다
          (
            angle: ((g.first + g.last) / 2).round(),
            distance:
                (g.map((a) => points[a]!).reduce((x, y) => x + y) / g.length)
                    .round(),
          ),
    ]..sort((x, y) => x.distance.compareTo(y.distance));
  }

  void _logNewObjects(List<DetectedObject> before) {
    for (final o in objects) {
      final isKnown = before.any(
        (b) =>
            (b.angle - o.angle).abs() <= 12 &&
            (b.distance - o.distance).abs() <= 25,
      );
      if (isKnown) continue;
      _log(
        o.distance <= warningDistance
            ? '접근 경고, ${o.distance} cm'
            : '물체 감지, ${o.distance} cm',
      );
    }
  }

  void _log(String message) {
    logs.insert(0, (time: DateTime.now(), message: message));
    if (logs.length > 50) logs.removeLast();
  }

  @override
  void dispose() {
    _timer.cancel();
    _settingsTimer?.cancel();
    _replyTimer?.cancel();
    _fakeSensor.stop();
    _serialSensor.close();
    super.dispose();
  }
}
