import 'package:arrava_mobile/models/notification_model.dart';
import 'package:arrava_mobile/parent/children/parent_child_card.dart';
import 'package:arrava_mobile/parent/children/parent_children_page.dart';
import 'package:arrava_mobile/parent/monitoring/parent_monitoring_menu.dart';
import 'package:arrava_mobile/parent/monitoring/parent_monitoring_page.dart';
import 'package:arrava_mobile/shared/widgets/app_bottom_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Anak Saya opens the details for each child without selecting', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ParentChildrenPage(
            children: const [
              {
                'id_pengguna': 'PGN-0004',
                'nama_pengguna': ' Dina ',
                'nama': 'Nama lama',
                'jenjang': 'SMP',
                'nisn': '1234567890',
                'total_poin': 150,
              },
              {
                'id_pengguna': 'PGN-0005',
                'nama_pengguna': 'Rafi',
                'jenjang': 'SD',
              },
              {'id_user': 6, 'nama': 'Ali'},
              {'id_pengguna': 'PGN-0007', 'nama_pengguna': ' '},
            ],
          ),
        ),
      ),
    );

    expect(
      tester.widget<ListTile>(find.widgetWithText(ListTile, 'Dina')).selected,
      isFalse,
    );
    expect(find.text('Nama lama'), findsNothing);
    expect(find.text('Nama belum tersedia'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
    expect(find.text('Buka Monitoring'), findsNothing);

    await tester.tap(find.text('Dina'));
    await tester.pumpAndSettle();
    expect(find.text('Informasi Anak'), findsOneWidget);
    expect(find.text('SMP'), findsOneWidget);
    expect(find.text('1234567890'), findsOneWidget);
    expect(find.text('150'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Informasi Anak'), findsNothing);
    await tester.tap(find.text('Rafi'));
    await tester.pumpAndSettle();
    expect(find.text('SD'), findsOneWidget);
    expect(find.text('1234567890'), findsNothing);
    expect(find.text('Total Poin'), findsNothing);
  });

  test('Attendance notifications preserve current and legacy student IDs', () {
    for (final (rawId, expected) in [
      ('PGN-0004', 'PGN-0004'),
      (4, '4'),
      (null, null),
    ]) {
      final notification = NotificationModel.fromJson({'anak_id': rawId});
      expect(notification.copyWith(isRead: true).anakId, expected);
      expect(notification.toJson()['anak_id'], expected);
    }
  });

  testWidgets('Monitoring shows API progress and opens every menu on mobile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const student = {'nama_pengguna': 'Dina', 'jenjang': 'SMP', 'nisn': '123'};
    ParentMonitoringMenu? openedMenu;
    int? openedTab;
    var changeChildRequested = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ParentMonitoringPage(
              childCard: ParentChildCard(
                student: student,
                onChange: () => changeChildRequested = true,
              ),
              student: student,
              stats: const {
                'modul_selesai': 3,
                'total_modul': 4,
                'total_quiz_dikerjakan': 5,
                'avg_nilai': 88.5,
              },
              onOpenMenu: (menu) => openedMenu = menu,
            ),
          ),
          bottomNavigationBar: AppBottomNavigation.parent(
            currentIndex: 2,
            onTap: (index) => openedTab = index,
          ),
        ),
      ),
    );

    expect(find.text('Dina'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('3 dari 4 modul telah tuntas.'), findsOneWidget);
    await tester.tap(find.text('Ubah'));
    expect(changeChildRequested, isTrue);

    for (final menu in ParentMonitoringMenu.values) {
      final tile = find.text(menu.title);
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      expect(openedMenu, menu);
    }

    for (final (index, label) in [
      (0, 'Beranda'),
      (1, 'Anak Saya'),
      (2, 'Monitoring'),
      (3, 'Profil'),
    ]) {
      await tester.tap(find.text(label));
      expect(openedTab, index);
    }

    expect(tester.takeException(), isNull);
  });
}
