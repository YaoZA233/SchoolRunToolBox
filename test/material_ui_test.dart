import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schoolrun_flutter/main.dart';
import 'package:schoolrun_flutter/store.dart';

void main() {
  testWidgets('home shortcuts navigate and fit a narrow screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = AppStore();
    int? selected;
    await tester.pumpWidget(MaterialApp(
      home: HomePage(store: store, onNavigate: (value) => selected = value),
    ));
    expect(find.text('工作台'), findsOneWidget);
    await tester.tap(find.text('路线库'));
    expect(selected, 2);
    await tester.ensureVisible(find.text('NFC 工具'));
    await tester.tap(find.text('NFC 工具'));
    expect(selected, 3);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('route library header fits a narrow screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(home: RouteLibraryPage(store: store)));
    expect(find.text('新建路线'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('route library reflects saved routes while open', (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('schoolrun/storage');
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(home: RouteLibraryPage(store: store)));
    expect(find.text('暂无本地路线'), findsOneWidget);
    await store.saveRoute('校园路线', []);
    await tester.pumpAndSettle();
    expect(find.text('校园路线'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('route search distinguishes no match and route actions work',
      (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('schoolrun/storage');
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final store = AppStore();
    await store.saveRoute('校园路线', []);
    await tester.pumpWidget(
        MaterialApp(theme: appTheme, home: RouteLibraryPage(store: store)));
    await tester.enterText(find.byType(TextField), '不存在');
    await tester.pumpAndSettle();
    expect(find.text('没有找到匹配的路线'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '校园');
    await tester.pumpAndSettle();
    expect(find.text('校园路线'), findsOneWidget);
    await tester.tap(find.byTooltip('路线操作'));
    await tester.pumpAndSettle();
    expect(find.text('编辑路线'), findsOneWidget);
    expect(find.text('删除路线'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('home fits a narrow screen with larger text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(
      theme: appTheme,
      home: MediaQuery(
        data: const MediaQueryData(
            size: Size(320, 700), textScaler: TextScaler.linear(1.3)),
        child: Scaffold(body: HomePage(store: store, onNavigate: (_) {})),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
