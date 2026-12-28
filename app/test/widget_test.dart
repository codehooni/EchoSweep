import 'package:echosweep/main.dart';
import 'package:echosweep/models/radar_controller.dart';
import 'package:echosweep/services/serial_sensor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('나뉘어 들어온 줄을 이어 붙이고 잘린 첫 줄은 버린다', () {
    final reader = LineReader();
    expect(reader.add('0,142\r\n91,1'.codeUnits), isEmpty);
    expect(reader.add('40\r\n92,0\r'.codeUnits), ['91,140']);
    expect(reader.add('\nSTOP\r\n'.codeUnits), ['92,0', 'STOP']);
    reader.reset();
    expect(reader.add('START\r\n90,50\r\n'.codeUnits), ['START', '90,50']);
  });

  test('각도,거리만 값으로 바꾼다', () {
    expect(parseMeasurement('90,142'), (90, 142));
    expect(parseMeasurement('90,517'), (90, 0)); // 측정 범위 밖
    for (final bad in ['', 'abc', '200,50', '90,', 'START', '\u00ff90,1']) {
      expect(parseMeasurement(bad), isNull);
    }
  });

  /// 연결하고 스캔 중인 상태. 가상 센서의 타이머는 test가 끝날 때 정리한다.
  RadarController scanningRadar() {
    final radar = RadarController()
      ..toggleConnection()
      ..toggleScan();
    addTearDown(radar.dispose);
    return radar;
  }

  test('이웃한 점을 물체 하나로 묶고 가까운 순서로 정렬한다', () {
    final radar = scanningRadar();
    for (final (a, d) in [
      (90, 0),
      (92, 142),
      (94, 141),
      (96, 0),
      (98, 30),
      (100, 30),
    ]) {
      radar.addMeasurement(a, d);
    }
    expect(radar.objects, [
      (angle: 99, distance: 30),
      (angle: 93, distance: 142),
    ]);
    expect(radar.nearest, (angle: 99, distance: 30));
    expect(radar.logs.first.message, '접근 경고, 30 cm');
  });

  test('다시 지나갈 때 물체가 없으면 점이 지워진다', () {
    final radar = scanningRadar();
    for (final (a, d) in [(92, 50), (94, 50), (96, 0), (93, 0), (90, 0)]) {
      radar.addMeasurement(a, d);
    }
    expect(radar.points, isEmpty);
    expect(radar.objects, isEmpty);
  });

  test('표시 거리와 스캔 각도 밖의 물체는 빠진다', () {
    final radar = scanningRadar()
      ..addMeasurement(92, 150)
      ..addMeasurement(94, 150);
    expect(radar.objects, hasLength(1));
    radar.setMaxDistance(100);
    expect(radar.objects, isEmpty);
    radar.setMaxDistance(200);
    expect(radar.objects, hasLength(1));
    radar.setScanRange(100, 165);
    expect(radar.objects, isEmpty);
  });

  test('정지 중에는 값을 받아도 바뀌지 않는다', () {
    final radar = scanningRadar()..toggleScan();
    radar.addMeasurement(120, 50);
    expect(radar.angle, 90);
    expect(radar.points, isEmpty);
  });

  testWidgets('연결, 스캔, 정면 이동, 연결 해제', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1264, 681);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MyApp());
    expect(find.text('연결 안 됨'), findsOneWidget);
    await tester.tap(find.text('스캔 시작')); // 연결 전에는 눌리지 않는다
    await tester.pump();
    expect(find.text('스캔 정지'), findsNothing);

    await tester.tap(find.text('연결'));
    await tester.pump();
    await tester.tap(find.text('스캔 시작').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('접근 경고'), findsOneWidget);

    await tester.tap(find.text('정면(90°)으로'));
    await tester.pump();
    expect(find.text('스캔 시작'), findsWidgets);
    expect(find.text('90'), findsNothing); // 숫자와 단위는 한 글자 묶음
    expect(find.text('90 °'), findsOneWidget);

    await tester.tap(find.text('연결 해제'));
    await tester.pump();
    expect(find.text('연결 안 됨'), findsOneWidget);
    expect(find.text('접근 경고'), findsNothing);
  });
}
