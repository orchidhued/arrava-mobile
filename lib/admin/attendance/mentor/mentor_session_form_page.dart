import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/mentor_attendance_model.dart';
import '../../../services/mentor_attendance_service.dart';
import '../../../shared/utils/id_date_format.dart';

/// Admin: formulir membuat sesi absensi mentor. Waktu diisi sebagai waktu WIB.
/// Berhasil -> halaman ditutup dengan membawa [MentorSession] (lengkap dengan token).
class MentorSessionFormPage extends StatefulWidget {
  const MentorSessionFormPage({super.key});

  @override
  State<MentorSessionFormPage> createState() => _MentorSessionFormPageState();
}

class _MentorSessionFormPageState extends State<MentorSessionFormPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _lateController = TextEditingController();

  late DateTime _startsAt;
  late DateTime _expiresAt;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = nowWib();
    _startsAt = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    _expiresAt = _startsAt.add(const Duration(hours: 2));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _lateController.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    );
    if (time == null) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _pickStart() async {
    final picked = await _pickDateTime(_startsAt);
    if (picked == null) return;
    setState(() {
      final duration = _expiresAt.difference(_startsAt);
      _startsAt = picked;
      // Pertahankan durasi sesi agar jam berakhir ikut bergeser.
      if (!_expiresAt.isAfter(_startsAt)) {
        _expiresAt = _startsAt.add(
          duration.isNegative ? const Duration(hours: 2) : duration,
        );
      }
    });
  }

  Future<void> _pickEnd() async {
    final picked = await _pickDateTime(_expiresAt);
    if (picked == null) return;
    setState(() => _expiresAt = picked);
  }

  String? _validate() {
    if (_titleController.text.trim().isEmpty) {
      return 'Judul sesi wajib diisi.';
    }
    if (!_expiresAt.isAfter(_startsAt)) {
      return 'Jam berakhir harus setelah jam mulai.';
    }
    final lateText = _lateController.text.trim();
    if (lateText.isNotEmpty) {
      final minutes = int.tryParse(lateText);
      if (minutes == null || minutes < 0) {
        return 'Batas keterlambatan harus berupa angka menit (0 atau lebih).';
      }
      if (_startsAt.add(Duration(minutes: minutes)).isAfter(_expiresAt)) {
        return 'Batas keterlambatan tidak boleh melewati jam berakhir sesi.';
      }
    }
    return null;
  }

  Future<void> _submit() async {
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final lateText = _lateController.text.trim();
      final session = await MentorAttendanceService.createSession(
        title: _titleController.text,
        startsAt: _startsAt,
        expiresAt: _expiresAt,
        lateAfterMinutes: lateText.isEmpty ? null : int.parse(lateText),
      );
      if (!mounted) return;
      Navigator.pop(context, session);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isSaving = false;
      });
    }
  }

  Widget _timeField({
    required String label,
    required DateTime value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: _isSaving ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          suffixIcon: const Icon(Icons.edit_calendar_outlined),
        ),
        child: Text(
          formatDateTimeId(value),
          style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Buat Sesi Absensi'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          TextField(
            controller: _titleController,
            enabled: !_isSaving,
            maxLength: 150,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Judul sesi',
              hintText: 'Contoh: Absensi Mentor Senin Pagi',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _timeField(
            label: 'Jam mulai (WIB)',
            value: _startsAt,
            onTap: _pickStart,
          ),
          const SizedBox(height: 16),
          _timeField(
            label: 'Jam berakhir (WIB)',
            value: _expiresAt,
            onTap: _pickEnd,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _lateController,
            enabled: !_isSaving,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Batas keterlambatan (menit, opsional)',
              helperText: 'Check-in setelah jam mulai + menit ini dicatat "terlambat". Kosongkan jika tidak ada batas.',
              helperMaxLines: 3,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.2),
                ),
              ),
              child: Text(
                _error!,
                style: const TextStyle(fontSize: 12, color: AppColors.error),
              ),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _isSaving ? null : _submit,
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Buat Sesi & Tampilkan QR'),
            ),
          ),
        ],
      ),
    );
  }
}
