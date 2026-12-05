
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prodigy_hub/main.dart';

void main() {
  testWidgets('Login, register, dan lupa password dapat dibuka',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const ProdigyHubApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();

    expect(find.text('WELCOME BACK'), findsOneWidget);
    expect(find.text('Sign in to your account'), findsOneWidget);

    await tester.tap(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('CREATE ACCOUNT'), findsOneWidget);
    expect(find.text('Buat akun Prodigy Hub'), findsOneWidget);

    final loginLink = find.text('Login');
    await tester.ensureVisible(loginLink);
    await tester.pumpAndSettle();
    await tester.tap(loginLink);
    await tester.pumpAndSettle();

    expect(find.text('WELCOME BACK'), findsOneWidget);

    final forgotPasswordLink = find.text('Lupa password?');
    await tester.ensureVisible(forgotPasswordLink);
    await tester.pumpAndSettle();
    await tester.tap(forgotPasswordLink);
    await tester.pumpAndSettle();

    expect(find.text('ACCOUNT RECOVERY'), findsOneWidget);
    expect(find.text('Lupa password?'), findsOneWidget);
    expect(tester.takeException(), isNull);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
