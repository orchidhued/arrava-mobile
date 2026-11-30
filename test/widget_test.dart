import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:arrava_mobile/admin/attendance/attendance_page.dart';
import 'package:arrava_mobile/main.dart';
import 'package:arrava_mobile/shared/screens/splash_screen.dart';
import 'package:arrava_mobile/admin/modules/providers/module_provider.dart';
import 'package:arrava_mobile/admin/quizzes/providers/quiz_provider.dart';

void main() {
  testWidgets('App smoke test - verifies MyApp loads the splash screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    // Build our app with providers
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ModuleProvider()),
          ChangeNotifierProvider(create: (_) => QuizProvider()),
        ],
        child: const MyApp(),
      ),
    );

    expect(find.byType(SplashScreen), findsOneWidget);
  });

  testWidgets('teacher attendance menu does not expose admin actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AttendanceActionMenu(isTeacher: true)),
    );

    expect(find.text('Riwayat Presensi'), findsOneWidget);
    expect(find.text('Absen Mentor'), findsOneWidget);
    expect(find.text('Kelola Kelas'), findsNothing);
    expect(find.text('Absensi Mentor'), findsNothing);
  });

  testWidgets('admin attendance menu exposes admin actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AttendanceActionMenu()));

    expect(find.text('Kelola Kelas'), findsOneWidget);
    expect(find.text('Absensi Mentor'), findsOneWidget);
    expect(find.text('Absen Mentor'), findsNothing);
  });
}
