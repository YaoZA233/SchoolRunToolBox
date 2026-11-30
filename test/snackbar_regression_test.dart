import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schoolrun_flutter/main.dart';
import 'package:schoolrun_flutter/models.dart';
import 'package:schoolrun_flutter/store.dart';

void main() {
  testWidgets('feedback remains legible on the snackbar surface',
      (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('schoolrun/storage'), (_) async => null);
    final store = AppStore();
    await tester.pumpWidget(
        MaterialApp(theme: appTheme, home: DebugLabPage(store: store)));
    await tester.tap(find.text('GPS 轨迹生成'));
    await tester.pumpAndSettle();
    final text = tester.widget<RichText>(find.descendant(
        of: find.text('请先保存一条至少包含两个点的路线'), matching: find.byType(RichText)));
    final background = appTheme.snackBarTheme.backgroundColor ??
        appTheme.colorScheme.inverseSurface;
    final color = text.text.style!.color!;
    expect(
        (color.computeLuminance() + .05) /
            (background.computeLuminance() + .05),
        greaterThanOrEqualTo(4.5));
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets('empty platform errors still show a useful message',
      (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('schoolrun/platform'), (call) async {
      if (call.method == 'pickRouteJson')
        throw PlatformException(code: 'failed', message: '  ');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(
        const MethodChannel('schoolrun/platform'), null));
    final store = AppStore();
    await tester.pumpWidget(
        MaterialApp(theme: appTheme, home: RouteLibraryPage(store: store)));
    await tester.tap(find.byTooltip('导入路线'));
    await tester.pumpAndSettle();
    expect(find.text('无法打开路线文件'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets('route editor feedback contains readable text', (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(
        theme: appTheme,
        home: RouteEditorPage(
          store: store,
          initialPoints: const [
            RoutePoint(latitude: 30, longitude: 120),
            RoutePoint(latitude: 30.001, longitude: 120.001),
          ],
        )));
    await tester.pumpAndSettle();
    tester
        .widget<AndroidView>(find.byType(AndroidView))
        .onPlatformViewCreated!(777);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await messenger.handlePlatformMessage(
        'schoolrun/baidu_map_777',
        const StandardMethodCodec().encodeMethodCall(const MethodCall(
            'mapClick', {'latitude': 31.0, 'longitude': 121.0})),
        null);
    await tester.pumpAndSettle();
    expect(find.text('离路线超过 20 米，请点击路线附近再添加顶点'), findsOneWidget);
    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snackBar.content, isA<Text>());
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets('map long press with an empty address displays useful feedback',
      (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('schoolrun/platform');
    messenger.setMockMethodCallHandler(
        channel,
        (call) async =>
            call.method == 'reverseGeocode' ? {'address': ''} : null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final store = AppStore();
    await tester.pumpWidget(
        MaterialApp(theme: appTheme, home: RouteEditorPage(store: store)));
    await tester.pumpAndSettle();
    tester
        .widget<AndroidView>(find.byType(AndroidView))
        .onPlatformViewCreated!(778);
    await messenger.handlePlatformMessage(
        'schoolrun/baidu_map_778',
        const StandardMethodCodec().encodeMethodCall(const MethodCall(
            'mapLongClick', {'latitude': 30.0, 'longitude': 120.0})),
        null);
    await tester.pumpAndSettle();
    expect(find.text('地图位置'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
