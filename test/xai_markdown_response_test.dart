import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/views/bot/widgets/xai_markdown_response.dart';

void main() {
  testWidgets('renders Markdown formatting in XAI responses', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: XaiMarkdownResponse(
            data: '### Evidence used\n\n- **Current rate**: LKR 12.5',
          ),
        ),
      ),
    );

    expect(find.byType(MarkdownBody), findsOneWidget);
    final renderedText = tester
        .widgetList<SelectableText>(find.descendant(
          of: find.byType(MarkdownBody),
          matching: find.byType(SelectableText),
        ))
        .map((widget) => widget.textSpan?.toPlainText() ?? widget.data ?? '')
        .join(' ');
    expect(renderedText, contains('Evidence used'));
    expect(renderedText, contains('Current rate'));
    expect(renderedText, isNot(contains('**')));
  });
}
