import 'package:flutter/material.dart';
import 'football_dc_wv_view.dart';

class FootballDcWvApp extends StatelessWidget {
  const FootballDcWvApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Football DC WV',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true),
        home: const FootballDcWvView(),
      );
}
