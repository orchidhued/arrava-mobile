import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/mentor_attendance_model.dart';
import '../../../services/mentor_attendance_service.dart';
import '../../../shared/utils/id_date_format.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/status_badge.dart';

enum _ResultKind { success, delayed, info, error }

/// Mentor/guru: check-in kehadiran dengan memindai QR yang ditampilkan admin,
/// atau memasukkan token secara manual. Check-in selalu atas nama akun yang login.
class MentorCheckInPage extends StatefulWidget {
  const MentorCheckInPage({super.key});

  @override
  State<MentorCheckInPage> createState() => _MentorCheckInPageState();
}

class _MentorCheckInPageState extends State<MentorCheckInPage> {
  final MobileScannerController _controller = MobileScannerController();
  final TextEditingController _manualController = TextEditingController();

  bool _isSubmitting = false;
  String? _message;
  _ResultKind _kind = _ResultKind.error;
  bool _lastIsCheckOut = false;
  bool _lastEarlyDeparture = false;

  bool _isLoadingRecords = true;
  List<MyMentorRecord> _records = [];
  String? _recordsError;

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    _manualController.dispose();
    super.dispose();
  }

  Future<void> _loadRecords() async {
    try {
      final records = await MentorAttendanceService.fetchMyRecords();
      if (!mounted) return;
      setState(() {
        _records = records;
        _recordsError = null;
        _isLoadingRecords = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _recordsError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingRecords = false;
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isSubmitting || _message != null) return;

    final values = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim())
        .whereType<String>()
        .where((value) => value.isNotEmpty);
    if (values.isEmpty) return;

    unawaited(_submit(values.first));
  }

  Future<void> _submit(String raw) async {
    if (raw.trim().isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      if (_controller.value.isRunning) await _controller.stop();
      final result = await MentorAttendanceService.checkIn(raw);
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _message = result.message;
        _lastIsCheckOut = result.isCheckOut;
        _lastEarlyDeparture = result.earlyDeparture;
        _kind = (result.isCheckOut ? result.earlyDeparture : result.isLate)
            ? _ResultKind.delayed
            : _ResultKind.success;
      });
      _manualController.clear();
      unawaited(_loadRecords());
    } on ApiResponseException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _message = switch (error.statusCode) {
          409 => 'Anda sudah check-in pada sesi ini. ${error.message}',
          422 => 'Token atau sesi tidak valid. ${error.message}',
          429 =>
            'Terlalu banyak percobaan. Coba lagi beberapa saat. ${error.message}',
          _ => error.message,
        };
        _kind = error.statusCode == 409 ? _ResultKind.info : _ResultKind.error;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _message = error.toString().replaceFirst('Exception: ', '');
        _kind = _ResultKind.error;
      });
    }
  }

  Future<void> _scanAgain() async {
    setState(() {
      _message = null;
      _isSubmitting = false;
    });
    try {
      await _controller.start();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message =
            'Kamera tidak dapat digunakan. Gunakan input token manual. ${error.toString().replaceFirst('Exception: ', '')}';
        _kind = _ResultKind.error;
      });
    }
  }

  Color get _kindColor {
    switch (_kind) {
      case _ResultKind.success:
        return AppColors.success;
      case _ResultKind.delayed:
        return AppColors.warning;
      case _ResultKind.info:
        return AppColors.info;
      case _ResultKind.error:
        return AppColors.error;
    }
  }

  IconData get _kindIcon {
    switch (_kind) {
      case _ResultKind.success:
        return Icons.check_circle_outline;
      case _ResultKind.delayed:
        return Icons.schedule;
      case _ResultKind.info:
        return Icons.info_outline;
      case _ResultKind.error:
        return Icons.error_outline;
    }
  }

  String get _kindTitle {
    switch (_kind) {
      case _ResultKind.success:
        return _lastIsCheckOut ? 'Check-out berhasil' : 'Check-in berhasil';
      case _ResultKind.delayed:
        return _lastIsCheckOut && _lastEarlyDeparture
            ? 'Check-out tercatat (pulang cepat)'
            : 'Check-in tercatat (terlambat)';
      case _ResultKind.info:
        return 'Sudah tercatat';
      case _ResultKind.error:
        return 'Tidak dapat memproses presensi';
    }
  }

  @override
  Widget build(BuildContext context) {
    final done =
        _kind == _ResultKind.success ||
        _kind == _ResultKind.delayed ||
        _kind == _ResultKind.info;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Absen Mentor'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          const Text(
            'Pindai QR yang ditampilkan admin untuk mencatat kehadiran Anda.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 300,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _controller,
                    onDetect: _onDetect,
                    onDetectError: (error, stackTrace) {
                      if (!mounted) return;
                      setState(() {
                        _message =
                            'QR tidak dapat dibaca. Gunakan input token manual. $error';
                        _kind = _ResultKind.error;
                      });
                    },
                    errorBuilder: (context, error) => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Kamera tidak dapat digunakan. Izinkan akses kamera atau masukkan token secara manual di bawah.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 3),
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                  if (_isSubmitting)
                    Container(
                      color: Colors.black45,
                      child: const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (_message != null) _buildResultCard(done),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: appCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Input token manual',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Gunakan jika kamera tidak tersedia atau izin kamera ditolak. Tempel token (atau tautan) dari admin.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _manualController,
                        enabled: !_isSubmitting,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          hintText: 'Token sesi',
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onSubmitted: _submit,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => _submit(_manualController.text),
                      child: const Text('Check-in'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Riwayat check-in saya',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (_isLoadingRecords)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (_recordsError != null)
            InlineErrorBox(message: _recordsError!, onRetry: _loadRecords)
          else if (_records.isEmpty)
            const Text(
              'Belum ada riwayat check-in.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            )
          else
            for (final record in _records) _recordTile(record),
        ],
      ),
    );
  }

  Widget _buildResultCard(bool done) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kindColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _kindColor.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Icon(_kindIcon, color: _kindColor, size: 32),
          const SizedBox(height: 6),
          Text(
            _kindTitle,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _kindColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _message!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: done
                ? FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Selesai'),
                  )
                : FilledButton(
                    onPressed: _scanAgain,
                    child: const Text('Pindai lagi'),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _recordTile(MyMentorRecord record) {
    final when = record.checkedInAt == null
        ? '-'
        : formatDateTimeId(record.checkedInAt!);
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  when,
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
}
