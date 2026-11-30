import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schoolrun_flutter/main.dart';
import 'package:schoolrun_flutter/models.dart';
import 'package:schoolrun_flutter/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const platform = MethodChannel('schoolrun/platform');
  const storage = MethodChannel('schoolrun/storage');
  const nfc = MethodChannel('schoolrun/nfc');
  const sensors = MethodChannel('schoolrun/sensors');

  setUp(() {
    messenger.setMockMethodCallHandler(platform, (call) async {
      if (call.method == 'nfcStatus')
        return {'available': true, 'enabled': true};
      return true;
    });
    messenger.setMockMethodCallHandler(storage, (_) async => null);
    messenger.setMockMethodCallHandler(nfc, (_) async => null);
    messenger.setMockMethodCallHandler(sensors, (_) async => null);
  });
  tearDown(() {
    for (final channel in [platform, storage, nfc, sensors]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
  });

  testWidgets('NFC registration can be cancelled after fields are cleared',
      (tester) async {
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(
        theme: appTheme, home: Scaffold(body: NfcPage(store: store))));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, '跳转 URL'), 'https://example.org');
    await tester.enterText(
        find.widgetWithText(TextField, '应用包名'), 'example.app');
    await tester.ensureVisible(find.text('模拟 NFC'));
    await tester.tap(find.text('模拟 NFC'));
    await tester.pumpAndSettle();
    expect(store.nfcDispatchArmed, isTrue);
    expect(find.text('取消登记'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '跳转 URL'), '');
    await tester.ensureVisible(find.text('取消登记'));
    await tester.tap(find.text('取消登记'));
    await tester.pumpAndSettle();
    expect(store.nfcDispatchArmed, isFalse);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('simulation action stays visible without scrolling',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = AppStore();
    final now = DateTime.now();
    final route = RouteDefinition(
        id: '1',
        name: '测试路线',
        createdAt: now,
        updatedAt: now,
        points: const [
          RoutePoint(latitude: 30, longitude: 120),
          RoutePoint(latitude: 30.001, longitude: 120.001)
        ]);
    await tester.pumpWidget(MaterialApp(
        theme: appTheme, home: SimulationPage(store: store, route: route)));
    await tester.pump();
    final button = find.widgetWithText(FilledButton, '开始模拟');
    expect(button, findsOneWidget);
    expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(700));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets('route options remain usable on a narrow screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(
      theme: appTheme,
      home: MediaQuery(
        data: const MediaQueryData(
            size: Size(320, 700), textScaler: TextScaler.linear(1.3)),
        child: RouteEditorPage(store: store),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('路线选项'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('隐私路线'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, '隐私路线'))
            .value,
        isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets('a partial NFC tag does not retain fields from a previous tag',
      (tester) async {
    final store = AppStore();
    await store.saveNfcFields(
        url: 'https://old.example', packageName: 'old.app');
    await tester.pumpWidget(MaterialApp(
        theme: appTheme, home: Scaffold(body: NfcPage(store: store))));
    await tester.pumpAndSettle();
    await messenger.handlePlatformMessage(
        'schoolrun/nfc',
        const StandardMethodCodec().encodeSuccessEnvelope({
          'url': 'https://new.example',
          'packageName': '',
          'text': '',
        }),
        null);
    await tester.pumpAndSettle();
    expect(store.nfcUrl, 'https://new.example');
    expect(store.nfcPackage, isEmpty);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('recording reports location startup failures', (tester) async {
    messenger.setMockMethodCallHandler(platform, (call) async {
      if (call.method == 'startLocation')
        throw PlatformException(code: 'location', message: '定位启动失败');
      return true;
    });
    final store = AppStore();
    await tester.pumpWidget(
        MaterialApp(theme: appTheme, home: RouteEditorPage(store: store)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('路线选项'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('录制移动路线'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('开始录制'));
    await tester.pumpAndSettle();
    expect(find.text('定位启动失败'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
