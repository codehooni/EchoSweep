import 'package:material_ui/material_ui.dart';

import '../models/radar_controller.dart';
import '../theme/app_colors.dart';

/// 오른쪽: 현재 측정값, 접근 경고, 감지된 물체, 기록
class SidePanel extends StatelessWidget {
  const SidePanel(this.radar, {super.key});

  final RadarController radar;

  @override
  Widget build(BuildContext context) {
    final nearest = radar.nearest;

    return Container(
      width: 350,
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: AppColors.divider)),
      ),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const _Title('현재 측정'),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                _BigNumber(
                  radar.distance == 0 ? '--' : '${radar.distance}',
                  'cm',
                ),
                const SizedBox(width: 28),
                _BigNumber(radar.connected ? '${radar.angle}' : '--', '°'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (nearest != null) ...[
            _WarningBox(nearest),
            const SizedBox(height: 24),
          ],
          const _Title('감지된 물체'),
          const _TableRow(['물체', '방향', '거리'], color: AppColors.subText),
          if (radar.objects.isEmpty)
            const _TableRow(['없음', '', ''], color: AppColors.dimText),
          for (final (i, o) in radar.objects.indexed)
            _TableRow(
              ['${i + 1}', '${o.angle}°', '${o.distance} cm'],
              color: o.distance <= radar.warningDistance
                  ? AppColors.warning
                  : AppColors.text,
              bold: o.distance <= radar.warningDistance,
            ),
          const SizedBox(height: 24),
          const _Title('기록'),
          for (final log in radar.logs) _LogRow(log),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.subText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BigNumber extends StatelessWidget {
  const _BigNumber(this.value, this.unit);

  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: value,
        style: const TextStyle(
          fontSize: 52,
          height: 1,
          fontWeight: FontWeight.w600,
        ),
        children: [
          TextSpan(
            text: ' $unit',
            style: const TextStyle(
              fontSize: 20,
              color: AppColors.subText,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _WarningBox extends StatelessWidget {
  const _WarningBox(this.object);

  final DetectedObject object;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.warningSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '접근 경고',
            style: TextStyle(
              color: AppColors.warning,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${object.angle}° 방향 ${object.distance} cm에 물체가 있습니다',
            style: const TextStyle(color: AppColors.warningText),
          ),
        ],
      ),
    );
  }
}

/// 표 한 줄. 첫 칸은 왼쪽, 나머지는 오른쪽 정렬
class _TableRow extends StatelessWidget {
  const _TableRow(this.cells, {required this.color, this.bold = false});

  final List<String> cells;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          for (final (i, cell) in cells.indexed)
            Expanded(
              child: Text(
                cell,
                textAlign: i == 0 ? TextAlign.left : TextAlign.right,
                style: TextStyle(
                  color: color,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow(this.log);

  final LogEntry log;

  @override
  Widget build(BuildContext context) {
    String two(int n) => n.toString().padLeft(2, '0');
    final t = log.time;

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text.rich(
        TextSpan(
          text: '${two(t.hour)}:${two(t.minute)}:${two(t.second)}   ',
          style: const TextStyle(color: AppColors.dimText, fontSize: 14),
          children: [
            TextSpan(
              text: log.message,
              style: const TextStyle(color: Color(0xFFB6C1C9)),
            ),
          ],
        ),
      ),
    );
  }
}
