import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schoolrun_flutter/getting_started.dart';
import 'package:schoolrun_flutter/main.dart';
import 'package:schoolrun_flutter/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const platform = MethodChannel('schoolrun/platform');
  const storage = MethodChannel('schoolrun/storage');

  tearDown(() {
    messenger.setMockMethodCallHandler(platform, null);
    messenger.setMockMethodCallHandler(storage, null);
  });

  testWidgets(
      'guide links missing permissions to settings and refreshes on return',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var allowed = false;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(platform, (call) async {
      calls.add(call.method);
      if (call.method == 'getSetupStatus') {
        return {
          'mockLocation': allowed,
          'developerOptions': true,
          'locationPermission': true,
          'locationEnabled': true,
          'overlay': false,
          'nfcAvailable': false,
          'nfcEnabled': false,
        };
      }
      return true;
    });
    await tester.pumpWidget(const MaterialApp(home: GettingStartedPage()));
    await tester.pump();
    expect(find.text('从一条路线开始'), findsOneWidget);
    await tester.ensureVisible(find.text('开发者选项'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('开发者选项'));
    expect(calls, contains('openMockLocationSettings'));
    allowed = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    final mockCard =
        find.ancestor(of: find.text('模拟位置'), matching: find.byType(Card));
    expect(find.descendant(of: mockCard, matching: find.text('已开启')),
        findsOneWidget);
    await tester.ensureVisible(find.text('悬浮窗设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('悬浮窗设置'));
    expect(calls, contains('openOverlayPermission'));
    await tester.scrollUntilVisible(find.text('设备不支持'), 300);
    await tester.pumpAndSettle();
    expect(find.text('NFC 设置'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('first launch shows the guide after consent and opens routes',
      (tester) async {
    String? saved;
    messenger.setMockMethodCallHandler(storage, (call) async {
      if (call.method == 'load') return saved;
      if (call.method == 'save') saved = call.arguments as String;
      return null;
    });
    messenger.setMockMethodCallHandler(platform, (call) async {
      if (call.method == 'getSetupStatus') return <String, bool>{};
      if (call.method == 'nfcStatus') return {'available': false, 'enabled': false};
      return true;
    });
    final store = AppStore();
    await store.load();
    await tester
        .pumpWidget(MaterialApp(theme: appTheme, home: AppShell(store: store)));
    await tester.pumpAndSettle();
    expect(find.text('使用前确认'), findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('同意并继续'));
    await tester.pumpAndSettle();
    expect(find.text('从一条路线开始'), findsOneWidget);
    await tester.tap(find.text('前往路线库'));
    await tester.pumpAndSettle();
    expect(store.onboardingComplete, isTrue);
    expect(find.text('暂无本地路线'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
    store.dispose();
  });

  test('onboarding completion persists and legacy users are not interrupted',
      () async {
    String? saved;
    messenger.setMockMethodCallHandler(storage, (call) async {
      if (call.method == 'load') return saved;
      if (call.method == 'save') saved = call.arguments as String;
      return null;
    });
    final fresh = AppStore();
    await fresh.load();
    expect(fresh.onboardingComplete, isFalse);
    await fresh.completeOnboarding();
    final restored = AppStore();
    await restored.load();
    expect(restored.onboardingComplete, isTrue);
    saved = jsonEncode({'legalAccepted': true});
    final legacy = AppStore();
    await legacy.load();
    expect(legacy.onboardingComplete, isTrue);
    fresh.dispose();
    restored.dispose();
    legacy.dispose();
  });
}
