import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/attendance_recap_model.dart';
import '../../../services/attendance_service.dart';

class DailyQuizConfigCard extends StatelessWidget {
  final AttendanceRecapSession session;
  final VoidCallback onEdit;

  const DailyQuizConfigCard({
    super.key,
    required this.session,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.quiz_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quiz Harian (Opsional)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  session.hasQuiz
                      ? '${session.displayQuizTitle} • Bobot ${session.effectiveQuizWeight}% Quiz / ${session.effectiveManualWeight}% Manual'
                      : 'Tidak dipilih (100% nilai manual guru)',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onEdit,
            child: Text(session.hasQuiz ? 'Ubah' : 'Pilih'),
          ),
        ],
      ),
    );
  }
}

Future<bool> showDailyQuizConfigSheet({
  required BuildContext context,
  required AttendanceRecapGateway gateway,
  required String sessionId,
  required AttendanceRecapSession session,
  required List<AttendanceRecapQuizOption> quizOptions,
}) async {
  String? selectedKode = session.hasQuiz ? session.kodeKuis : null;
  final weightController = TextEditingController(
    text: (session.bobotKuis ?? AttendanceRecapSession.defaultQuizWeight)
        .toString(),
  );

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
              'Quiz Harian Sesi',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Jika siswa tidak mengerjakan quiz, nilai manual tetap menjadi 100%.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              initialValue: quizOptions.any((q) => q.kodeKuis == selectedKode)
                  ? selectedKode
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Pilih Quiz Harian',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('-- Tanpa Quiz Harian (100% Manual) --'),
                ),
                for (final quiz in quizOptions)
                  DropdownMenuItem<String?>(
                    value: quiz.kodeKuis,
                    child: Text(
                      quiz.judulKuis,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) => setSheetState(() => selectedKode = val),
            ),
            if (selectedKode != null) ...[
              const SizedBox(height: 12),
              TextField(
                controller: weightController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Bobot Nilai Quiz (%)',
                  hintText: '0 - 100 (contoh: 30)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Simpan Konfigurasi'),
            ),
          ],
        ),
      ),
    ),
  );

  final weightRaw = weightController.text;
  weightController.dispose();

  if (confirmed != true || !context.mounted) return false;

  final validation = DailyQuizConfigInput.validate(
    kodeKuis: selectedKode,
    weightRaw: weightRaw,
  );

  if (validation.error != null || validation.input == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          validation.error ?? 'Bobot quiz harus angka antara 0 sampai 100.',
        ),
      ),
    );
    return false;
  }

  try {
    await gateway.saveDailyQuizConfig(
      sessionId: sessionId,
      input: validation.input!,
    );
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Konfigurasi quiz harian berhasil disimpan.'),
      ),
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
