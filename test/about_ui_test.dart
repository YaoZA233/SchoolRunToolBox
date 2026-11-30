import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schoolrun_flutter/main.dart';
import 'package:schoolrun_flutter/store.dart';
import 'package:schoolrun_flutter/update.dart';

void main() {
  testWidgets('about page displays version and opens both repositories',
      (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final opened = <String>[];
    messenger.setMockMethodCallHandler(updateChannel,
        (call) async => call.method == 'version' ? '2.1.1' : null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('schoolrun/platform'), (call) async {
      if (call.method == 'openUrl') {
        opened.add((call.arguments as Map)['url'] as String);
        return true;
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(updateChannel, null);
      messenger.setMockMethodCallHandler(
          const MethodChannel('schoolrun/platform'), null);
    });
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(
        theme: appTheme, home: Scaffold(body: MinePage(store: store))));
    await tester.ensureVisible(find.text('关于软件'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('关于软件'));
    await tester.pumpAndSettle();
    expect(find.text('版本 2.1.1'), findsOneWidget);
    expect(find.text('YaoZA233'), findsOneWidget);
    await tester.tap(find.text('GitHub'));
    await tester.tap(find.text('Gitee'));
    expect(opened, [AboutAppPage.githubUrl, AboutAppPage.giteeUrl]);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('failed repository launch shows feedback', (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(updateChannel, (_) async => '2.1.1');
    messenger.setMockMethodCallHandler(
        const MethodChannel('schoolrun/platform'), (_) async => false);
    addTearDown(() {
      messenger.setMockMethodCallHandler(updateChannel, null);
      messenger.setMockMethodCallHandler(
          const MethodChannel('schoolrun/platform'), null);
    });
    await tester
        .pumpWidget(MaterialApp(theme: appTheme, home: const AboutAppPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('GitHub'));
    await tester.pumpAndSettle();
    expect(find.text('无法打开链接，请检查浏览器设置'), findsOneWidget);
  });
}
