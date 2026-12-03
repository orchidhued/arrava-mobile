import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../services/attendance_service.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/app_card.dart';
import '../classes/class_list_page.dart';
import 'attendance_history_page.dart';
import 'attendance_recap_page.dart';
import 'mentor/mentor_checkin_page.dart';
import 'mentor/mentor_sessions_page.dart';

class AttendancePage extends StatefulWidget {
  final bool isTeacher;

  const AttendancePage({super.key, this.isTeacher = false});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _sessions = [];

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final sessions = await AttendanceService.fetchActiveSessions();
      if (mounted) {
        setState(() {
          _sessions = sessions;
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

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(
      child: Column(
        children: [
          AppHeader(title: 'Presensi', onNotificationTap: () {}),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadSessions,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  const Text(
                    'Presensi Siswa',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pilih jenjang dan sesi untuk melihat rekap presensi siswa.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AttendanceActionMenu(isTeacher: widget.isTeacher),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Presensi per Jenjang',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_sessions.length} sesi',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isLoading && _sessions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(36),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else if (_error != null)
                    _buildErrorState()
                  else if (_sessions.isEmpty)
                    _buildEmptyState()
                  else
                    ..._buildSessionsByJenjang(),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (Scaffold.maybeOf(context) != null) return content;
    return Scaffold(backgroundColor: AppColors.background, body: content);
  }

  List<Widget> _buildSessionsByJenjang() {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final session in _sessions) {
      final kelas = session['kelas'] is Map
          ? Map<String, dynamic>.from(session['kelas'] as Map)
          : <String, dynamic>{};
      final jenjang = (session['jenjang'] ?? kelas['jenjang'])?.toString().trim();
      grouped
          .putIfAbsent(
            jenjang == null || jenjang.isEmpty ? 'Jenjang lainnya' : jenjang,
            () => [],
          )
          .add(session);
    }

    return grouped.entries.expand((entry) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 10),
          child: Text(
            entry.key,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        ...entry.value.map(_buildSessionCard),
      ];
    }).toList();
  }

  Widget _buildSessionCard(Map<String, dynamic> session) {
    final kelas = session['kelas'] is Map
        ? Map<String, dynamic>.from(session['kelas'] as Map)
        : <String, dynamic>{};
    final sessionId = (session['kode_sesi'] ?? session['id_sesi'])?.toString();
    final className =
        (session['tingkat_kelas'] ?? kelas['nama'])?.toString() ?? 'Kelas';
    final title =
        (session['mapel'] ?? session['judul'])?.toString() ?? 'Sesi presensi';
    final meeting = session['pertemuan_ke']?.toString();
    final jenjang = (session['jenjang'] ?? kelas['jenjang'])?.toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: sessionId == null || sessionId.isEmpty
              ? null
              : () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => AttendanceRecapPage(
                        sessionId: sessionId,
                        sessionTitle: title,
                        className: className,
                        jenjang: jenjang ?? 'Jenjang lainnya',
                      ),
                    ),
                  );
                  if (mounted) await _loadSessions();
                },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow3D,
                  offset: Offset(0, 4),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFB2E7FC),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.class_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        className,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunitoSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$title${meeting == null ? '' : ' • Pertemuan $meeting'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunitoSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Lihat siswa hadir dan tidak hadir',
                        style: GoogleFonts.nunitoSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.event_busy_outlined,
            size: 42,
            color: AppColors.textTertiary,
          ),
          SizedBox(height: 12),
          Text(
            'Belum ada sesi aktif',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Sesi untuk kelas yang aktif hari ini akan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: AppColors.error,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _loadSessions,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}

class AttendanceActionMenu extends StatelessWidget {
  final bool isTeacher;

  const AttendanceActionMenu({super.key, this.isTeacher = false});

  @override
  Widget build(BuildContext context) {
    final actions =
        <({IconData icon, String title, String subtitle, Widget page})>[
          (
            icon: Icons.history_rounded,
            title: 'Riwayat Presensi',
            subtitle: 'Lihat riwayat sesi presensi siswa',
            page: const AttendanceHistoryPage(),
          ),
          if (isTeacher)
            (
              icon: Icons.qr_code_scanner_rounded,
              title: 'Absen Mentor',
              subtitle: 'Scan QR atau masukkan token untuk check-in',
              page: const MentorCheckInPage(),
            )
          else ...[
            (
              icon: Icons.qr_code_2_rounded,
              title: 'Absensi Mentor',
              subtitle: 'Lihat sesi, tampilkan QR, dan rekap presensi',
              page: const MentorSessionsPage(),
            ),
            (
              icon: Icons.class_outlined,
              title: 'Kelola Kelas',
              subtitle: 'Atur tingkat kelas, jadwal, dan guru',
              page: const ClassListPage(),
            ),
          ],
        ];

    return Column(
      children: [
        for (final action in actions)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(builder: (_) => action.page),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: appCardDecoration(),
                  child: Row(
                    children: [
                      Icon(action.icon, color: AppColors.primary, size: 25),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              action.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              action.subtitle,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
