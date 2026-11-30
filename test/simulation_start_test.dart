import 'dart:async';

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
  RouteDefinition route() {
    final now = DateTime.now();
    return RouteDefinition(
        id: 'test',
        name: '路线',
        createdAt: now,
        updatedAt: now,
        points: const [
          RoutePoint(latitude: 30, longitude: 120),
          RoutePoint(latitude: 30.01, longitude: 120.01),
        ]);
  }

  setUp(() => messenger.setMockMethodCallHandler(storage, (_) async => null));
  tearDown(() {
    messenger.setMockMethodCallHandler(platform, null);
    messenger.setMockMethodCallHandler(storage, null);
  });

  testWidgets('start is disabled while the permission check is pending',
      (tester) async {
    final check = Completer<Map<String, bool>>();
    var checks = 0;
    messenger.setMockMethodCallHandler(platform, (call) async {
      if (call.method == 'checkMockLocation') {
        checks++;
        return check.future;
      }
      return true;
    });
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(
        theme: appTheme, home: SimulationPage(store: store, route: route())));
    await tester.tap(find.text('开始模拟'));
    await tester.pump();
    expect(
        tester.widget<FilledButton>(find.byType(FilledButton).first).onPressed,
        isNull);
    expect(checks, 1);
    check.complete({'allowed': false});
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('failed NFC dispatch keeps registration available',
      (tester) async {
    messenger.setMockMethodCallHandler(platform, (call) async {
      if (call.method == 'checkMockLocation') return {'allowed': true};
      if (call.method == 'startRouteSimulation') return false;
      return true;
    });
    final store = AppStore();
    await store.saveNfcFields(
        url: 'https://example.org', packageName: 'example.app');
    store.armNfcDispatch(true);
    await tester.pumpWidget(MaterialApp(
        theme: appTheme, home: SimulationPage(store: store, route: route())));
    await tester.tap(find.text('开始模拟'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(store.nfcDispatchArmed, isTrue);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  testWidgets('leaving during service startup stops the late-started service',
      (tester) async {
    final start = Completer<bool>();
    final calls = <String>[];
    messenger.setMockMethodCallHandler(platform, (call) async {
      calls.add(call.method);
      if (call.method == 'checkMockLocation') return {'allowed': true};
      if (call.method == 'startMockLocation') return start.future;
      return true;
    });
    final store = AppStore();
    await tester.pumpWidget(MaterialApp(
        theme: appTheme, home: SimulationPage(store: store, route: route())));
    await tester.tap(find.text('开始模拟'));
    await tester.pump();
    expect(calls, contains('startMockLocation'));
    await tester.pumpWidget(const SizedBox());
    final stopsBefore =
        calls.where((call) => call == 'stopMockLocation').length;
    start.complete(true);
    await tester.pump();
    expect(calls.where((call) => call == 'stopMockLocation').length,
        greaterThan(stopsBefore));
    expect(calls, isNot(contains('pushLocation')));
    store.dispose();
  });
}
