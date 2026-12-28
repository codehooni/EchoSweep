import 'package:material_ui/material_ui.dart';

import '../models/radar_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/control_panel.dart';
import '../widgets/radar_painter.dart';
import '../widgets/side_panel.dart';
import '../widgets/top_bar.dart';

class MyPage extends StatefulWidget {
  const MyPage({super.key});

  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  final _radar = RadarController();

  @override
  void dispose() {
    _radar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      // _radar의 값이 바뀔 때마다 화면을 다시 만든다
      body: ListenableBuilder(
        listenable: _radar,
        builder: (context, _) => Column(
          children: [
            TopBar(_radar),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: RadarPainter(_radar),
                          ),
                        ),
                        ControlPanel(_radar),
                      ],
                    ),
                  ),
                  SidePanel(_radar),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
