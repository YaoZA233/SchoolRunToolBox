import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schoolrun_flutter/main.dart';
import 'package:schoolrun_flutter/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('schoolrun/storage');
  String? saved;

  setUp(() {
    saved = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'save') saved = call.arguments as String;
      if (call.method == 'load') return saved;
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('settings switches update immediately and survive reload',
      (tester) async {
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(home: SettingsPage(store: store)));

    final tile = find.widgetWithText(SwitchListTile, '速度自然浮动');
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    expect(store.dynamicIntensity, isFalse);

    final restored = AppStore();
    await restored.load();
    expect(restored.dynamicIntensity, isFalse);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
    restored.dispose();
  });

  testWidgets('settings tutorial can open the route library', (tester) async {
    const platform = MethodChannel('schoolrun/platform');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(platform, (_) async => <String, bool>{});
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger.setMockMethodCallHandler(platform, null));
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(home: SettingsPage(store: store)));
    await tester.tap(find.text('回顾教程'));
    await tester.pumpAndSettle();
    expect(find.text('从一条路线开始'), findsOneWidget);
    await tester.tap(find.text('前往路线库'));
    await tester.pumpAndSettle();
    expect(find.text('暂无本地路线'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('回顾教程'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('history updates while its page is open', (tester) async {
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(home: HistoryPage(store: store)));
    expect(find.text('还没有操作记录'), findsOneWidget);
    await store.recordHistory(title: '测试记录', detail: '已保存');
    await tester.pumpAndSettle();
    expect(find.text('测试记录'), findsOneWidget);
    await store.clearHistory();
    await tester.pumpAndSettle();
    expect(find.text('还没有操作记录'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('simulation settings and preferences stay in sync',
      (tester) async {
    final store = AppStore();
    await store.saveSimulation(store.simulation.copyWith(
      dynamicIntensity: false,
      naturalPath: true,
      naturalAltitude: true,
    ));
    await tester.pumpWidget(MaterialApp(home: SettingsPage(store: store)));
    expect(
        tester
            .widget<SwitchListTile>(
                find.widgetWithText(SwitchListTile, '速度自然浮动'))
            .value,
        isFalse);
    expect(
        tester
            .widget<SwitchListTile>(
                find.widgetWithText(SwitchListTile, '路线自然偏移'))
            .value,
        isTrue);
    await store.updateSettings(altitude: false);
    expect(store.simulation.naturalPath, isTrue);
    expect(store.simulation.naturalAltitude, isFalse);
    final restored = AppStore();
    await restored.load();
    expect(restored.naturalPath, isTrue);
    expect(restored.naturalAltitude, isFalse);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
    restored.dispose();
  });
}
