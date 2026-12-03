import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/mentor_attendance_model.dart';
import '../../../services/mentor_attendance_service.dart';
import '../../../shared/utils/id_date_format.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/status_badge.dart';

/// Admin: rekap absensi mentor per sesi (sudah dan belum check-in).
/// Dimuat ulang otomatis tiap 15 detik selama halaman terbuka.
class MentorSessionReportPage extends StatefulWidget {
  final String sessionId;
  final String sessionTitle;

  const MentorSessionReportPage({
    super.key,
    required this.sessionId,
    required this.sessionTitle,
  });

  @override
  State<MentorSessionReportPage> createState() =>
      _MentorSessionReportPageState();
}

class _MentorSessionReportPageState extends State<MentorSessionReportPage> {
  bool _isLoading = true;
  String? _error;
  MentorReport? _report;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final report = await MentorAttendanceService.fetchReport(
        widget.sessionId,
      );
      if (!mounted) return;
      setState(() {
        _report = report;
        _error = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        if (!silent) _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rekap Absensi Mentor'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: _buildContent(),
        ),
      ),
    );
  }

  List<Widget> _buildContent() {
    final report = _report;
    if (_isLoading && report == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(36),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      ];
    }
    if (_error != null && report == null) {
      return [InlineErrorBox(message: _error!, onRetry: _load)];
    }
    if (report == null) return const [];

    final session = report.session;
    return [
      if (_error != null) InlineErrorBox(message: _error!, onRetry: _load),
      Text(
        widget.sessionTitle,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        '${formatDateTimeId(session.startsAt)} – ${formatTimeId(session.expiresAt)} • ${session.statusLabel}',
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          _summaryTile('Hadir', report.presentCount, AppColors.success),
          const SizedBox(width: 8),
          _summaryTile('Terlambat', report.lateCount, AppColors.warning),
          const SizedBox(width: 8),
          _summaryTile('Belum', report.notYetCount, AppColors.textTertiary),
        ],
      ),
      const SizedBox(height: 20),
      const Text(
        'Sudah check-in',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 8),
      if (report.records.isEmpty)
        _emptyNote('Belum ada mentor/guru yang check-in.')
      else
        for (final record in report.records) _recordTile(record),
      const SizedBox(height: 20),
      const Text(
        'Belum check-in',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 8),
      if (report.absentees.isEmpty)
        _emptyNote('Semua mentor/guru sudah check-in.')
      else
        for (final absentee in report.absentees) _absenteeTile(absentee),
    ];
  }

  Widget _summaryTile(String label, int value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyNote(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
    );
  }

  Widget _recordTile(MentorRecord record) {
    final time = record.checkedInAt == null
        ? '-'
        : formatTimeId(record.checkedInAt!);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: appCardDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Check-in pukul $time',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          StatusBadge(
            label: record.isLate ? 'Terlambat' : 'Hadir',
            color: record.isLate ? AppColors.warning : AppColors.success,
          ),
        ],
      ),
    );
  }

  Widget _absenteeTile(MentorAbsentee absentee) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.person_outline,
            color: AppColors.textTertiary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              absentee.name,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
