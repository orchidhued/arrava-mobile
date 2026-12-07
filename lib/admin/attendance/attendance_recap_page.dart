import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/attendance_recap_model.dart';
import '../../services/attendance_service.dart';
import 'attendance_scanner_page.dart';
import 'widgets/attendance_recap_student_tile.dart';
import 'widgets/attendance_recap_summary.dart';
import 'widgets/daily_quiz_config_card.dart';
import 'widgets/student_attendance_editor_sheet.dart';

class AttendanceRecapPage extends StatefulWidget {
  final String sessionId;
  final String sessionTitle;
  final String className;
  final String jenjang;
  final AttendanceRecapGateway gateway;

  const AttendanceRecapPage({
    super.key,
    required this.sessionId,
    required this.sessionTitle,
    required this.className,
    required this.jenjang,
    this.gateway = const HttpAttendanceRecapAdapter(),
  });

  @override
  State<AttendanceRecapPage> createState() => _AttendanceRecapPageState();
}

class _AttendanceRecapPageState extends State<AttendanceRecapPage> {
  bool _isLoading = true;
  String? _error;
  AttendanceRecap? _recap;
  AttendanceRecapFilter _filter = AttendanceRecapFilter.all;

  @override
  void initState() {
    super.initState();
    _loadRecap();
  }

  Future<void> _loadRecap() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final recap = await widget.gateway.fetchSessionRecap(widget.sessionId);
      if (mounted) {
        setState(() {
          _recap = recap;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openScanner() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AttendanceScannerPage(
          sessionId: widget.sessionId,
          sessionTitle: widget.sessionTitle,
          className: widget.className,
        ),
      ),
    );
    if (mounted) await _loadRecap();
  }

  Future<void> _handleEditStudent(
    AttendanceRecap recap,
    AttendanceRecapStudent student,
  ) async {
    final saved = await showStudentAttendanceEditorSheet(
      context: context,
      gateway: widget.gateway,
      sessionId: widget.sessionId,
      session: recap.session,
      student: student,
    );
    if (saved && mounted) {
      await _loadRecap();
    }
  }

  Future<void> _handleEditDailyQuiz(AttendanceRecap recap) async {
    final saved = await showDailyQuizConfigSheet(
      context: context,
      gateway: widget.gateway,
      sessionId: widget.sessionId,
      session: recap.session,
      quizOptions: recap.quizOptions,
    );
    if (saved && mounted) {
      await _loadRecap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final recap = _recap;
    final filteredStudents =
        recap?.filteredStudents(_filter) ?? const <AttendanceRecapStudent>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.jenjang),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openScanner,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Scan QR'),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadRecap,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
            Text(
              widget.sessionTitle,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.jenjang} • ${widget.className}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            if (_isLoading && recap == null)
              const Padding(
                padding: EdgeInsets.all(36),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_error != null)
              AttendanceRecapErrorCard(
                message: _error!,
                onRetry: _loadRecap,
              )
            else if (recap != null) ...[
              AttendanceRecapSummaryCards(summary: recap.summary),
              const SizedBox(height: 12),
              DailyQuizConfigCard(
                session: recap.session,
                onEdit: () => _handleEditDailyQuiz(recap),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Daftar Siswa',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${filteredStudents.length} siswa',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AttendanceRecapFilters(
                summary: recap.summary,
                selectedFilter: _filter,
                onFilterChanged: (filter) => setState(() => _filter = filter),
              ),
              const SizedBox(height: 10),
              if (filteredStudents.isEmpty)
                const AttendanceRecapEmptyState()
              else
                ...filteredStudents.map(
                  (student) => AttendanceRecapStudentTile(
                    student: student,
                    onTap: () => _handleEditStudent(recap, student),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
