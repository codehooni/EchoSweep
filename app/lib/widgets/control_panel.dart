import 'package:material_ui/material_ui.dart';

import '../models/radar_controller.dart';
import '../theme/app_colors.dart';

/// 아래: 스캔 시작/정지, 정면 이동, 설정 슬라이더 4개
class ControlPanel extends StatelessWidget {
  const ControlPanel(this.radar, {super.key});

  final RadarController radar;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 170, child: _buttons()),
          const SizedBox(width: 40),
          Expanded(
            child: Column(
              children: [
                _LabeledSlider(
                  label: '스캔 각도',
                  valueText: '${radar.startAngle}° ~ ${radar.endAngle}°',
                  slider: RangeSlider(
                    values: RangeValues(
                      radar.startAngle.toDouble(),
                      radar.endAngle.toDouble(),
                    ),
                    max: 180,
                    padding: EdgeInsets.zero, // 다른 슬라이더와 폭 맞추기
                    divisions: 36, // 5도 단위
                    onChanged: (v) =>
                        radar.setScanRange(v.start.round(), v.end.round()),
                  ),
                ),
                _slider(
                  label: '회전 속도',
                  valueText: '초당 ${radar.speed}°',
                  value: radar.speed,
                  min: 10,
                  max: 90,
                  step: 5,
                  onChanged: radar.setSpeed,
                ),
              ],
            ),
          ),
          const SizedBox(width: 40),
          Expanded(
            child: Column(
              children: [
                _slider(
                  label: '표시 거리',
                  valueText: '${radar.maxDistance} cm',
                  value: radar.maxDistance,
                  min: 50,
                  max: 400,
                  step: 10,
                  onChanged: radar.setMaxDistance,
                ),
                _slider(
                  label: '경고 거리',
                  valueText: '${radar.warningDistance} cm',
                  value: radar.warningDistance,
                  min: 10,
                  max: 200,
                  step: 10,
                  color: AppColors.warning,
                  onChanged: radar.setWarningDistance,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buttons() {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    );
    const textStyle = TextStyle(
      fontFamily: 'Segoe UI',
      fontFamilyFallback: ['Malgun Gothic'],
      fontSize: 16,
      fontWeight: FontWeight.w600,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: const Color(0xFF0D1A17),
              shape: shape,
              textStyle: textStyle,
            ),
            onPressed: radar.connected ? radar.toggleScan : null,
            child: Text(radar.scanning ? '스캔 정지' : '스캔 시작'),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.text,
              side: const BorderSide(color: AppColors.border),
              shape: shape,
              textStyle: textStyle,
            ),
            onPressed: radar.connected ? radar.moveToCenter : null,
            child: const Text('정면(90°)으로'),
          ),
        ),
      ],
    );
  }

  Widget _slider({
    required String label,
    required String valueText,
    required int value,
    required int min,
    required int max,
    required int step,
    required ValueChanged<int> onChanged,
    Color color = AppColors.accent,
  }) {
    return _LabeledSlider(
      label: label,
      valueText: valueText,
      color: color,
      slider: Slider(
        value: value.toDouble(),
        min: min.toDouble(),
        max: max.toDouble(),
        divisions: (max - min) ~/ step,
        onChanged: (v) => onChanged(v.round()),
      ),
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  const _LabeledSlider({
    required this.label,
    required this.valueText,
    required this.slider,
    this.color = AppColors.accent,
  });

  final String label;
  final String valueText;
  final Widget slider;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Row(
            children: [
              Text(label, style: const TextStyle(color: AppColors.subText)),
              const Spacer(),
              Text(valueText),
            ],
          ),
          SizedBox(
            height: 32,
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                activeTrackColor: color,
                inactiveTrackColor: AppColors.border,
                thumbColor: AppColors.text,
                overlayColor: color.withValues(alpha: 0.15),
                activeTickMarkColor: Colors.transparent,
                inactiveTickMarkColor: Colors.transparent,
                trackShape: const RoundedRectSliderTrackShape(),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                rangeThumbShape: const RoundRangeSliderThumbShape(
                  enabledThumbRadius: 8,
                ),
                showValueIndicator: ShowValueIndicator.never,
              ),
              child: slider,
            ),
          ),
        ],
      ),
    );
  }
}
