import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_sample_app/main.dart';

void main() {
  testWidgets('ToDoを追加できる', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // 初期のToDoが表示されている。
    expect(find.text('Flutterのサンプルアプリを動かす'), findsOneWidget);

    // テキストを入力して追加する。
    await tester.enterText(find.byType(TextField), 'テストタスク');
    await tester.tap(find.text('追加'));
    await tester.pump();

    // 追加したToDoが表示される。
    expect(find.text('テストタスク'), findsOneWidget);
  });
}
