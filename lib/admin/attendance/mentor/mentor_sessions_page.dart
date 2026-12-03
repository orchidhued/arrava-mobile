import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/mentor_attendance_model.dart';
import '../../../services/mentor_attendance_service.dart';
import '../../../shared/utils/id_date_format.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/status_badge.dart';
import 'mentor_session_form_page.dart';
import 'mentor_session_qr_page.dart';

/// Admin: daftar sesi absensi mentor/guru. Ketuk sesi untuk menampilkan QR.
class MentorSessionsPage extends StatefulWidget {
  const MentorSessionsPage({super.key});

  @override
  State<MentorSessionsPage> createState() => _MentorSessionsPageState();
}

class _MentorSessionsPageState extends State<MentorSessionsPage> {
  bool _isLoading = true;
  String? _error;
  List<MentorSession> _sessions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final sessions = await MentorAttendanceService.fetchSessions();
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _createSession() async {
    final created = await Navigator.push<MentorSession>(
      context,
      MaterialPageRoute<MentorSession>(
        builder: (_) => const MentorSessionFormPage(),
      ),
    );
    if (!mounted) return;

    if (created != null) {
      await _openQr(created.id);
    } else {
      await _load();
    }
  }

  Future<void> _openQr(String sessionId) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => MentorSessionQrPage(sessionId: sessionId),
      ),
    );
    if (mounted) await _load();
  }

  Color _statusColor(MentorSession session) {
    if (session.isActive) return AppColors.success;
    if (session.isClosed) return AppColors.textTertiary;
    return AppColors.warning;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Absensi Mentor'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createSession,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Buat Sesi'),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
          children: [
            const Text(
              'Buat sesi, tampilkan QR di layar, lalu mentor/guru memindainya dari aplikasi untuk check-in.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            if (_isLoading && _sessions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(36),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_error != null)
              InlineErrorBox(message: _error!, onRetry: _load)
            else if (_sessions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(
                  child: Text(
                    'Belum ada sesi absensi. Ketuk "Buat Sesi".',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              )
            else
              for (final session in _sessions) _buildCard(session),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(MentorSession session) {
    final lateText = session.lateAfterMinutes == null
        ? 'Tanpa batas terlambat'
        : 'Terlambat setelah ${session.lateAfterMinutes} menit';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openQr(session.id),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: appCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        session.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: session.statusLabel,
                      color: _statusColor(session),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatDateTimeId(session.startsAt)} – ${formatTimeId(session.expiresAt)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  lateText,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    StatusBadge(
                      label: '${session.presentCount} hadir',
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: '${session.lateCount} terlambat',
                      color: AppColors.warning,
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.qr_code_2_rounded,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
