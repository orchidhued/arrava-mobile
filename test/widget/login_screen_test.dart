import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arrava_mobile/auth/login.dart';
import 'package:arrava_mobile/auth/password_reset_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  group('LoginScreen Widget Tests', () {
    testWidgets('Renders all login form elements properly', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      // Gunakan pump durasi karena LoginScreen memiliki continuous ticker background
      await tester.pump(const Duration(milliseconds: 100));

      // Check fields
      expect(find.text('Username atau Email'), findsOneWidget);
      expect(find.text('Kata Sandi'), findsOneWidget);
      expect(find.text('Ingat saya'), findsOneWidget);
      expect(find.text('Lupa kata sandi?'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);
    });

    testWidgets('Shows validation errors when submitting empty form', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      await tester.pump(const Duration(milliseconds: 100));

      // Click "Masuk" button without filling the form
      await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
      await tester.pump(const Duration(milliseconds: 50));

      // Verify validation error messages
      expect(find.text('Username atau email wajib diisi'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
    });
  });

  testWidgets('reset handles errors and returns to login after success', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var updates = 0;
    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map;
      expect(request.headers['authorization'], isNull);
      final path = request.url.path;
      if (path == '/api/lupa-password') {
        if (body['email'] == 'unknown@arrava.test') {
          return http.Response('{"message":"Email belum terdaftar"}', 422);
        }
        expect(body['email'], 'siswa@arrava.test');
        return http.Response(
          '{"success":true,"request_id":"test-id","retry_after":0}',
          200,
        );
      }
      expect(body['request_id'], 'test-id');
      if (path.endsWith('/kirim-ulang')) {
        return http.Response(
          '{"success":true,"request_id":"test-id","retry_after":60}',
          200,
        );
      }
      if (path.endsWith('/otp')) {
        if (body['code'] == '111111') {
          return http.Response('{"message":"Kode OTP salah."}', 422);
        }
        if (body['code'] == '222222') {
          return http.Response(
            '{"message":"Kode OTP kedaluwarsa. Minta kode baru."}',
            422,
          );
        }
        expect(body['code'], '012345');
        return http.Response(
          '{"success":true,"reset_token":"test-token"}',
          200,
        );
      }
      expect(path, '/api/lupa-password/baru');
      expect(body['reset_token'], 'test-token');
      expect(body['password'], 'kata-sandi-baru');
      expect(body['password_confirmation'], body['password']);
      updates++;
      return http.Response('{"success":true}', 200);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      Future<void> tap(String label) async {
        await tester.tap(find.text(label).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
      }

      await tap('Lupa kata sandi?');
      final fields = find.descendant(
        of: find.byType(PasswordResetPage),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.first, 'unknown@arrava.test');
      await tap('Kirim kode OTP');
      expect(find.text('Email belum terdaftar'), findsOneWidget);
      await tester.enterText(fields.first, 'siswa@arrava.test');
      await tap('Kirim kode OTP');
      await tester.enterText(fields.first, '111111');
      await tap('Verifikasi kode');
      expect(find.text('Kode OTP salah.'), findsOneWidget);
      await tester.enterText(fields.first, '222222');
      await tap('Verifikasi kode');
      expect(find.text('Kode OTP kedaluwarsa. Minta kode baru.'), findsOneWidget);
      await tap('Kirim ulang kode');
      expect(find.textContaining('Kirim ulang dalam'), findsOneWidget);
      await tester.enterText(fields.first, '012345');
      await tap('Verifikasi kode');
      await tester.enterText(fields.at(0), 'kata-sandi-baru');
      await tester.enterText(fields.at(1), 'tidak-cocok');
      await tap('Simpan kata sandi');
      expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);
      expect(updates, 0);
      await tester.enterText(fields.at(1), 'kata-sandi-baru');
      await tap('Simpan kata sandi');
      expect(updates, 1);
      expect(
        find.text('Kata sandi berhasil diubah. Silakan masuk kembali.'),
        findsOneWidget,
      );
      expect(find.text('siswa@arrava.test'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }, () => client);
  });
}
