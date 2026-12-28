import 'package:flutter/material.dart';

import 'football_dc_wv_view.dart';

class FootballDcWvApp extends StatelessWidget {
  const FootballDcWvApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Football DC WV',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff54edbb),
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xff0b121a),
    ),
    home: const FootballDcWvView(),
  );
}
