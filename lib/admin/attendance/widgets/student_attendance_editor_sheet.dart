import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/attendance_recap_model.dart';
import '../../../services/attendance_service.dart';

Future<bool> showStudentAttendanceEditorSheet({
  required BuildContext context,
  required AttendanceRecapGateway gateway,
  required String sessionId,
  required AttendanceRecapSession session,
  required AttendanceRecapStudent student,
}) async {
  if (student.idSiswa.isEmpty) return false;

  String selectedStatus = student.editableStatus;
  final noteController = TextEditingController(text: student.keterangan ?? '');
  final scoreController = TextEditingController(
    text: student.nilaiPresensi == null
        ? ''
        : formatAttendanceScore(student.nilaiPresensi),
  );
  final assessmentNoteController = TextEditingController(
    text: student.catatanPenilaian ?? '',
  );
  bool isStar = student.statusBintang;

  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (ctx, setSheetState) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Status & Penilaian Harian',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              student.nama,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in const [
                  ('hadir', 'Hadir'),
                  ('izin', 'Izin'),
                  ('sakit', 'Sakit'),
                  ('alpha', 'Alpha'),
                ])
                  ChoiceChip(
                    label: Text(entry.$2),
                    selected: selectedStatus == entry.$1,
                    onSelected: (_) =>
                        setSheetState(() => selectedStatus = entry.$1),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Keterangan presensi (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            if (selectedStatus == 'hadir') ...[
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Penilaian Harian',
                style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              if (session.hasQuiz) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quiz: ${session.displayQuizTitle} (${session.effectiveQuizWeight}%)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        student.nilaiKuis != null
                            ? 'Nilai Quiz: ${formatAttendanceScore(student.nilaiKuis)}${student.nilaiHarianFinal != null ? ' • Nilai Akhir: ${formatAttendanceScore(student.nilaiHarianFinal)}' : ''}'
                            : 'Siswa belum mengerjakan quiz (100% nilai manual).',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: scoreController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Nilai Harian (0–100)',
                  hintText: 'Kosongkan jika belum dinilai',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: assessmentNoteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan Penilaian (opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Siswa Bintang ⭐'),
                subtitle: const Text('Maksimal 1 siswa bintang per sesi'),
                value: isStar,
                onChanged: (val) => setSheetState(() => isStar = val),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    ),
  );

  final noteRaw = noteController.text;
  final scoreRaw = scoreController.text;
  final assessmentNoteRaw = assessmentNoteController.text;
  noteController.dispose();
  scoreController.dispose();
  assessmentNoteController.dispose();

  if (confirmed != true || !context.mounted) return false;

  final validation = StudentAttendanceInput.validate(
    status: selectedStatus,
    keteranganRaw: noteRaw,
    scoreRaw: scoreRaw,
    assessmentNoteRaw: assessmentNoteRaw,
    isStar: isStar,
  );

  if (validation.error != null || validation.input == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          validation.error ?? 'Nilai harian harus angka antara 0 sampai 100.',
        ),
      ),
    );
    return false;
  }

  try {
    await gateway.saveStudentAttendance(
      sessionId: sessionId,
      studentId: student.idSiswa,
      input: validation.input!,
    );
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Data ${student.nama} berhasil diperbarui.')),
    );
    return true;
  } catch (error) {
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString().replaceFirst('Exception: ', '')),
      ),
    );
    return false;
  }
}
