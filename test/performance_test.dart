import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/theme/app_theme.dart';

void main() {
  testWidgets('backdrop blur is disabled on phone layouts only',
      (tester) async {
    final previous = AppGlass.blurEnabled;
    addTearDown(() => AppGlass.blurEnabled = previous);
    AppGlass.blurEnabled = true;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    bool? useBlur;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            useBlur = AppGlass.useBlur(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    tester.view.physicalSize = const Size(360, 800);
    await tester.pump();
    expect(useBlur, isFalse);

    tester.view.physicalSize = const Size(1280, 900);
    await tester.pump();
    expect(useBlur, isTrue);
  });
}
