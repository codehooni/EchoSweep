import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_libserialport/flutter_libserialport.dart';

/// 보드가 보내는 `각도,거리`와 `START`, `STOP`을 읽고, 명령을 보낸다.
class SerialSensor {
  SerialSensor({
    required this.onMeasured,
    required this.onScanChanged,
    required this.onDisconnected,
  });

  final void Function(int angle, int distance) onMeasured;
  final ValueChanged<bool> onScanChanged; // 보드가 스캔을 시작(true)/정지(false)
  final VoidCallback onDisconnected; // USB가 빠지는 등 연결이 끊겼을 때

  final _lines = LineReader();
  SerialPort? _port;
  Timer? _timer;

  static List<String> listPorts() {
    try {
      return SerialPort.availablePorts;
    } catch (e) {
      debugPrint('COM 포트 목록을 읽지 못함: $e');
      return [];
    }
  }

  /// ST-LINK가 연결된 포트. 없으면 null
  static String? findStLink(List<String> names) {
    for (final name in names) {
      final port = SerialPort(name);
      try {
        final description = port.description ?? '';
        if (description.toLowerCase().contains('stlink')) return name;
      } catch (_) {
        // 정보를 읽을 수 없는 포트는 건너뛴다
      } finally {
        port.dispose();
      }
    }
    return null;
  }

  /// 포트를 연다. 실패하면 false
  bool open(String name, int baudRate) {
    close();
    SerialPort? port;
    try {
      port = SerialPort(name);
      if (!port.openReadWrite()) throw SerialPort.lastError ?? '열 수 없음';
      port.config = SerialPortConfig()
        ..baudRate = baudRate
        ..bits = 8
        ..parity = SerialPortParity.none
        ..stopBits = 1
        ..setFlowControl(SerialPortFlowControl.none);
      port.flush(SerialPortBuffer.input); // 쌓여 있던 예전 값 버리기
    } catch (e) {
      debugPrint('$name 열기 실패: $e');
      if (port != null) _release(port);
      return false;
    }
    _port = port;
    _lines.reset();
    _timer = Timer.periodic(const Duration(milliseconds: 20), (_) => _read());
    return true;
  }

  /// 보드의 버튼을 누른 것과 같다.
  void toggleScan() => _send('T');

  /// 멈추고 정면(90도)을 본다.
  void moveToCenter() => _send('C');

  void setScanRange(int start, int end) => _send('R$start,$end');

  void setSpeed(int speed) => _send('V$speed');

  void setWarningDistance(int distance) => _send('W$distance');

  void _send(String command) {
    try {
      _port?.write(ascii.encode('$command\n'), timeout: 100);
    } catch (e) {
      debugPrint('명령 보내기 실패: $e');
    }
  }

  void close() {
    _timer?.cancel();
    _timer = null;
    final port = _port;
    _port = null;
    if (port != null) _release(port);
  }

  void _release(SerialPort port) {
    try {
      if (port.isOpen) port.close();
    } catch (_) {
      // 이미 빠진 포트일 수 있다
    }
    port.dispose();
  }

  void _read() {
    final port = _port;
    if (port == null) return;

    final Uint8List bytes;
    try {
      final count = port.bytesAvailable;
      if (count < 0) throw '포트 오류';
      if (count == 0) return;
      bytes = port.read(count);
    } catch (e) {
      debugPrint('시리얼 읽기 실패: $e');
      close();
      onDisconnected();
      return;
    }

    for (final line in _lines.add(bytes)) {
      if (line == 'START' || line == 'STOP') {
        onScanChanged(line == 'START');
      } else if (parseMeasurement(line) case (final angle, final distance)) {
        onMeasured(angle, distance);
      }
    }
  }
}

/// `90,142`를 (각도, 거리)로 바꾼다. 형식이 다르면 null
(int, int)? parseMeasurement(String line) {
  final match = RegExp(r'^(\d{1,3}),(\d{1,5})$').firstMatch(line);
  if (match == null) return null;
  final angle = int.parse(match[1]!);
  final distance = int.parse(match[2]!);
  if (angle > 180) return null;
  // HC-SR04가 잴 수 있는 400cm를 넘으면 감지되지 않은 것으로 본다
  return (angle, distance > 400 ? 0 : distance);
}

/// 받은 바이트를 모아서 완성된 줄만 돌려준다.
class LineReader {
  String _buffer = '';
  bool _isFirst = true;

  void reset() {
    _buffer = '';
    _isFirst = true;
  }

  List<String> add(List<int> bytes) {
    _buffer += ascii.decode(bytes, allowInvalid: true);
    final lines = _buffer.split('\n').map((l) => l.trim()).toList();
    _buffer = _buffer.substring(_buffer.lastIndexOf('\n') + 1);
    lines.removeLast(); // 아직 끝나지 않은 줄

    // 통신 속도가 틀리면 줄바꿈이 오지 않으므로 계속 쌓이지 않게 한다
    if (_buffer.length > 100) _buffer = '';

    // 첫 줄이 숫자면 중간부터 받았을 수 있어서 버린다 (90,142 => 0,142)
    if (_isFirst && lines.isNotEmpty) {
      _isFirst = false;
      if (parseMeasurement(lines.first) != null) lines.removeAt(0);
    }
    return lines;
  }
}
