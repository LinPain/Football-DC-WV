import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_dc_wv/football_dc_wv/football_dc_wv_app.dart';
import 'package:football_dc_wv/football_dc_wv/football_dc_wv_view.dart';

void main() {
  testWidgets('Root opens hosted game directly', (tester) async {
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          final app = const FootballDcWvApp().build(context) as MaterialApp;
          expect(app.home, isA<FootballDcWvView>());
          expect(
            (app.home as FootballDcWvView).url,
            'https://footbal.deeplearn.vn/',
          );
          return const SizedBox.shrink();
        },
      ),
    );
  });
}
