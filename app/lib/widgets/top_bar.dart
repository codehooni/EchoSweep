import 'package:material_ui/material_ui.dart';

import '../models/radar_controller.dart';
import '../theme/app_colors.dart';

/// 맨 위: 앱 이름, 연결 상태, 포트와 통신 속도, 연결 버튼
class TopBar extends StatelessWidget {
  const TopBar(this.radar, {super.key});

  final RadarController radar;

  @override
  Widget build(BuildContext context) {
    final connected = radar.connected;
    final (status, statusColor) = switch (radar) {
      RadarController(error: final e?) => (e, AppColors.warning),
      RadarController(connected: false) => ('연결 안 됨', AppColors.subText),
      RadarController(scanning: true, receiving: false) => (
        '신호 없음',
        AppColors.point,
      ),
      _ => ('연결됨', AppColors.accent),
    };

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          const Text(
            'EchoSweep',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 24),
          const Spacer(),
          Icon(Icons.circle, size: 9, color: statusColor),
          const SizedBox(width: 6),
          Flexible(
            flex: 8,
            child: Text(
              status,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: statusColor),
            ),
          ),
          const SizedBox(width: 14),
          _Dropdown<String>(
            value: radar.selectedPort,
            items: radar.ports,
            // 연결된 동안에는 바꿀 수 없다
            onChanged: connected ? null : radar.selectPort,
          ),
          const SizedBox(width: 14),
          _Dropdown<int>(
            value: radar.baudRate,
            items: radar.baudRates,
            onChanged: connected ? null : radar.selectBaudRate,
          ),
          const SizedBox(width: 14),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.text,
              side: const BorderSide(color: AppColors.border),
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            onPressed: radar.toggleConnection,
            child: Text(connected ? '연결 해제' : '연결'),
          ),
        ],
      ),
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final List<T> items;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 12, right: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: DropdownButton<T>(
        value: value,
        underline: const SizedBox(),
        focusColor: Colors.transparent,
        dropdownColor: AppColors.surface,
        iconSize: 20,
        style: DefaultTextStyle.of(context).style,
        onChanged: onChanged == null ? null : (v) => onChanged!(v as T),
        items: [
          for (final item in items)
            DropdownMenuItem(value: item, child: Text('$item')),
        ],
      ),
    );
  }
}
