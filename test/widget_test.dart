// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:countlens/app.dart';
import 'package:countlens/services/history_controller.dart';
import 'package:countlens/services/image_store.dart';
import 'package:countlens/services/secure_key_store.dart';
import 'package:countlens/services/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpApp(WidgetTester tester, Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final settings =
      SettingsController(sp, secureStore: InMemorySecureKeyStore());
  final history = HistoryController(sp, createImageStore());
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: history),
      ],
      child: const CountLensApp(),
    ),
  );
  // The onboarding screen runs a repeating scan animation, so pump fixed
  // frames instead of waiting for all animations to settle.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
}

void main() {
  setUpAll(() async {
    final body = FontLoader('PlusJakartaSans')
      ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-Variable.ttf'));
    await body.load();
    final display = FontLoader('SpaceGrotesk')
      ..addFont(rootBundle.load('assets/fonts/SpaceGrotesk-Variable.ttf'));
    await display.load();
  });

  testWidgets('onboarding can be skipped and leads to the home screen',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester, {});
    expect(find.text('CountLens'), findsOneWidget);
    expect(find.textContaining('One shot.'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.textContaining('in one shot.'), findsOneWidget);
    expect(find.text('Construction'), findsWidgets);
    expect(find.text('Steel Pipes'), findsWidgets);
  });

  testWidgets('home and history tabs render for an onboarded user',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester, {'countlens.onboarded': true});
    expect(find.textContaining('in one shot.'), findsOneWidget);
    expect(find.text('Browse models'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.history_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('No saved counts yet'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.home_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining('in one shot.'), findsOneWidget);
  });
}
