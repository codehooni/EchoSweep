import 'package:material_ui/material_ui.dart';

import 'pages/my_page.dart';
import 'theme/app_colors.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Echo Sweep',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Segoe UI',
        fontFamilyFallback: const ['Malgun Gothic'],
        textTheme: const TextTheme(
          bodyMedium: TextStyle(fontSize: 15, color: AppColors.text),
        ),
      ),
      home: const MyPage(),
    );
  }
}
