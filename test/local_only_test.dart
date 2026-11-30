import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schoolrun_flutter/main.dart';
import 'package:schoolrun_flutter/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('schoolrun/storage');

  testWidgets('legacy account data is removed without losing local settings',
      (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    String? saved;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'load') {
        return jsonEncode({
          'shareBaseUrl': 'https://old.example',
          'authToken': 'old-token',
          'dynamicIntensity': false,
          'nfcUrl': 'https://example.org',
        });
      }
      if (call.method == 'save') saved = call.arguments as String;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final store = AppStore();
    await store.load();
    expect(store.dynamicIntensity, isFalse);
    expect(store.nfcUrl, 'https://example.org');
    await store.updateSettings(path: true);
    final json = jsonDecode(saved!) as Map<String, dynamic>;
    expect(json.containsKey('authToken'), isFalse);
    expect(json.containsKey('shareBaseUrl'), isFalse);
    expect(json['nfcUrl'], 'https://example.org');
    expect(json['naturalPath'], isTrue);
    store.dispose();
  });

  testWidgets('settings and help have no account or sharing entries',
      (tester) async {
    final store = AppStore();
    await tester
        .pumpWidget(MaterialApp(theme: appTheme, home: MinePage(store: store)));
    expect(find.text('内部账号'), findsNothing);
    expect(find.text('共享中心'), findsNothing);
    expect(find.text('模拟与权限设置'), findsOneWidget);
    await tester
        .pumpWidget(MaterialApp(theme: appTheme, home: TipsPage(store: store)));
    expect(find.text('绘制路线'), findsOneWidget);
    expect(find.text('发布'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
