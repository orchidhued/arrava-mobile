import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/mentor_attendance_model.dart';
import '../../../services/mentor_attendance_service.dart';
import '../../../shared/utils/id_date_format.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/status_badge.dart';
import 'mentor_session_report_page.dart';

/// Admin: QR besar untuk sesi absensi mentor (ditampilkan di layar/proyektor),
/// token untuk input manual, rekap, dan tombol tutup sesi.
class MentorSessionQrPage extends StatefulWidget {
  final String sessionId;

  const MentorSessionQrPage({super.key, required this.sessionId});

  @override
  State<MentorSessionQrPage> createState() => _MentorSessionQrPageState();
}

class _MentorSessionQrPageState extends State<MentorSessionQrPage> {
  bool _isLoading = true;
  bool _isClosing = false;
  String? _error;
  MentorSession? _session;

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
      final session = await MentorAttendanceService.fetchSession(
        widget.sessionId,
      );
      if (!mounted) return;
      setState(() {
        _session = session;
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

  Future<void> _copy(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$label disalin.')));
  }

  Future<void> _close() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tutup sesi?'),
        content: const Text(
          'Mentor/guru tidak bisa check-in lagi pada sesi ini. Data kehadiran tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Tutup sesi'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isClosing = true);
    try {
      await MentorAttendanceService.closeSession(widget.sessionId);
      if (!mounted) return;
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isClosing = false);
    }
  }

  void _openReport() {
    final session = _session;
    if (session == null) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => MentorSessionReportPage(
          sessionId: session.id,
          sessionTitle: session.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('QR Absensi Mentor'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _session == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    final session = _session;
    if (_error != null || session == null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: InlineErrorBox(
          message: _error ?? 'Sesi tidak ditemukan.',
          onRetry: _load,
        ),
      );
    }

    // Non-null agar aman dipakai pada widget (Dart tidak mempromosikan tipe lewat variabel bool).
    final String url = session.checkInUrl ?? '';
    final String token = session.token ?? '';
    final bool canShowQr = session.isActive && url.isNotEmpty;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: appCardDecoration(),
            child: Column(
              children: [
                Text(
                  session.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                StatusBadge(
                  label: session.statusLabel,
                  color: session.isActive
                      ? AppColors.success
                      : (session.isClosed
                            ? AppColors.textTertiary
                            : AppColors.warning),
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatDateTimeId(session.startsAt)} – ${formatTimeId(session.expiresAt)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (session.lateAfterMinutes != null)
                  Text(
                    'Terlambat setelah ${session.lateAfterMinutes} menit',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                const SizedBox(height: 16),
                if (canShowQr)
                  QrImageView(
                    data: url,
                    version: QrVersions.auto,
                    size: 280,
                    padding: const EdgeInsets.all(12),
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Colors.black,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Colors.black,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      session.isClosed
                          ? 'Sesi ini sudah ditutup, sehingga QR tidak dapat dipakai lagi.'
                          : 'Sesi ini sudah berakhir, sehingga QR tidak dapat dipakai lagi.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                if (canShowQr) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Mentor/guru: pindai QR ini dari aplikasi untuk check-in',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (canShowQr && token.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: appCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Token (input manual jika kamera tidak tersedia)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    token,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => _copy('Token', token),
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Salin token'),
                      ),
                      TextButton.icon(
                        onPressed: () => _copy('Tautan', url),
                        icon: const Icon(Icons.link, size: 18),
                        label: const Text('Salin tautan'),
                      ),
                    ],
                  ),
                  const Text(
                    'Hanya admin yang melihat token ini. Jangan bagikan ke orang di luar mentor/guru.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _openReport,
                    icon: const Icon(Icons.fact_check_outlined),
                    label: const Text('Lihat rekap'),
                  ),
                ),
              ),
              if (session.isActive) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isClosing ? null : _close,
                      icon: const Icon(Icons.lock_outline),
                      label: Text(_isClosing ? 'Menutup...' : 'Tutup sesi'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
