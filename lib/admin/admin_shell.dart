import 'package:flutter/material.dart';

import 'profile/admin_profile_page.dart';
import 'teachers/teacher_page.dart';
import 'modules/module_page.dart';
import '../shared/widgets/app_bottom_navigation.dart';
import 'dashboard/admin_dashboard_page.dart';
import 'students/student_page.dart';
import 'quizzes/quiz_menu_page.dart';
import 'attendance/attendance_page.dart';

class AdminShell extends StatefulWidget {
  final bool isTeacher;
  const AdminShell({super.key, this.isTeacher = false});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildCurrentPage(),

      bottomNavigationBar: AppBottomNavigation(
        isTeacher: widget.isTeacher,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }

  Widget _buildCurrentPage() {
    if (widget.isTeacher) {
      switch (_currentIndex) {
        case 0:
          return AdminDashboardPage(isTeacher: true);
        case 1:
          return const ModulePage();
        case 2:
          return const QuizMenuPage();
        case 3:
          return const AttendancePage(isTeacher: true);
        case 4:
          return const AdminProfilePage();
        default:
          return AdminDashboardPage(isTeacher: true);
      }
    }

    switch (_currentIndex) {
      case 0:
        return AdminDashboardPage(isTeacher: false);

      case 1:
        return const ModulePage();

      case 2:
        return const TeacherPage();

      case 3:
        return const StudentPage();

      case 4:
        return const AttendancePage();

      case 5:
        return const QuizMenuPage();

      default:
        return AdminDashboardPage(isTeacher: false);
    }
  }
}
